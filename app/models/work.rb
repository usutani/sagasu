class Work < ApplicationRecord
  include Editable, Linkable, Mergeable, Searchable, Trashable

  KINDS = %w[ film tv video stage music book comic art game other ]

  has_many :releases, -> { order(:released_on, :id) }, dependent: :destroy, inverse_of: :work
  has_many :credits, -> { order(:id) }, dependent: :destroy, inverse_of: :work
  has_many :creators, through: :credits

  accepts_nested_attributes_for :releases, :credits, allow_destroy: true, reject_if: :all_blank

  normalizes :title, with: -> { _1.strip.presence }
  normalizes :reading, with: -> { Searchable.hiragana(_1.unicode_normalize(:nfkc)).squish.presence }

  before_validation :cache_first_release

  validates :title, presence: true
  validates :kind, inclusion: { in: KINDS }
  validate :no_repeated_credits, :no_repeated_releases

  scope :newest_first, -> { order(Arel.sql("works.released_on DESC NULLS LAST, works.id DESC")) }
  scope :oldest_first, -> { order(Arel.sql("works.released_on ASC NULLS LAST, works.id")) }
  scope :released_in, ->(year) { where(id: Release.where("released_on LIKE ?", "#{sanitize_sql_like(year)}%").select(:work_id)) }

  # Each word may be in the title or in any name of anyone credited. Next to other words, it may also be
  # the kind, as in "水瀬 映画". On its own it isn't, so that titles with "映画" in them aren't buried.
  scope :search, ->(query) do
    words = Searchable.words(query)

    words.inject(all) do |works, word|
      found = unscoped.including_word(word).or(unscoped.credited_to(Creator.kept.including_word(word)))
      found = found.or(unscoped.where(kind: kinds_called(word))) if words.many?
      works.merge(found)
    end
  end

  scope :credited_to, ->(creators) { where(id: Credit.where(creator_id: creators.select(:id)).select(:work_id)) }

  # "配信・映像" goes by either half.
  def self.kinds_called(word)
    KINDS.select do |kind|
      name = I18n.t(kind, scope: "work.kinds")
      [ name, *name.split("・") ].any? { |called| Searchable.fold(called) == word }
    end
  end

  # Credits of creators in the trash stay out of sight.
  def listed_credits
    credits.reject { |credit| credit.creator&.trashed? }
  end

  # Possibly the same work, registered twice. A film of a book shares its title but isn't the same work.
  def similar
    others = self.class.kept.where.not(id: id).with_word([ title, reading ])
    others = others.where(kind: [ kind, "other" ]) unless kind == "other"
    others.newest_first.limit(10).includes(:releases, :links, :editor, credits: [ :name, creator: :names ]).to_a
  end

  def later_releases
    releases.drop(1)
  end

  private
    def kept_releases
      releases.reject(&:marked_for_destruction?)
    end

    # Listings sort by the first date in SQL.
    def cache_first_release
      self.released_on = kept_releases.filter_map(&:released_on).min
    end

    def no_repeated_releases
      if kept_releases.uniq { |release| [ release.released_on, release.release_type, release.label ] }.size < kept_releases.size
        errors.add :releases, :taken
      end
    end

    def no_repeated_credits
      kept = credits.reject(&:marked_for_destruction?)
      errors.add :credits, :taken if kept.uniq { |credit| [ credit.creator_id, credit.role ] }.size < kept.size
    end

    def fill_in_from(other)
      self.reading ||= other.reading
    end

    # The duplicate keeps its own rows, so that it still makes sense in the trash.
    def take_ties_of(other)
      other.releases.each { |release| take_release release }
      other.credits.each { |credit| take_credit credit }
    end

    # "2010" and "2010-11" are the same occasion, known more or less closely.
    def take_release(release)
      own = releases.reload.detect do |candidate|
        candidate.label == release.label && PartialDate.compare(candidate.released_on, release.released_on).zero? &&
          [ candidate.release_type, release.release_type ].compact.uniq.size < 2
      end

      if own
        own.update!(released_on: [ own.released_on, release.released_on ].max_by(&:length), release_type: own.release_type || release.release_type)
      else
        releases.create!(release.slice(:released_on, :release_type, :label))
      end
    end

    # Unvalidated, as the creator may be in the trash for now.
    def take_credit(credit)
      same_creator = credits.where(creator_id: credit.creator_id)

      if own = same_creator.find_by(role: credit.role) || (same_creator.first if credit.role.nil?)
        own.update!(name_id: own.name_id || credit.name_id)
      else
        credits.build(credit.slice(:creator_id, :name_id, :role)).save!(validate: false)
      end
    end

    def searchable_words
      [ title, reading ]
    end
end
