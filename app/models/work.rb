class Work < ApplicationRecord
  include Editable, Linkable, Searchable, Trashable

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

  # By title, or by any name of anyone credited.
  scope :search, ->(query) do
    matching(query).or(where(id: Credit.where(creator_id: Creator.kept.matching(query).select(:id)).select(:work_id)))
  end

  # Credits of creators in the trash stay out of sight.
  def listed_credits
    credits.reject { |credit| credit.creator&.trashed? }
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

    def searchable_words
      [ title, reading ]
    end
end
