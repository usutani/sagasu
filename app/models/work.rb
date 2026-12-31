class Work < ApplicationRecord
  include Editable, Linkable, Searchable

  KINDS = %w[ film tv video stage music book comic art game other ]
  RELEASE_TYPES = %w[ announced released opened broadcast streamed staged ]

  has_many :credits, -> { order(:id) }, dependent: :destroy, inverse_of: :work
  has_many :creators, through: :credits

  accepts_nested_attributes_for :credits, allow_destroy: true, reject_if: :all_blank

  normalizes :title, with: -> { _1.strip.presence }
  normalizes :reading, with: -> { Searchable.hiragana(_1.unicode_normalize(:nfkc)).squish.presence }
  normalizes :released_on, with: -> { PartialDate.normalize(_1) }
  normalizes :release_type, with: -> { _1.presence }

  validates :title, presence: true
  validates :kind, inclusion: { in: KINDS }
  validates :release_type, inclusion: { in: RELEASE_TYPES }, allow_nil: true
  validates :released_on, partial_date: true, allow_nil: true
  validate :no_repeated_credits

  scope :newest_first, -> { order(Arel.sql("works.released_on DESC NULLS LAST, works.id DESC")) }
  scope :oldest_first, -> { order(Arel.sql("works.released_on ASC NULLS LAST, works.id")) }
  scope :released_in, ->(year) { where("works.released_on LIKE ?", "#{sanitize_sql_like(year)}%") }

  # By title, or by any name of anyone credited.
  scope :search, ->(query) do
    matching(query).or(where(id: Credit.where(creator_id: Creator.matching(query).select(:id)).select(:work_id)))
  end

  def self.years
    where.not(released_on: nil).distinct.pluck(Arel.sql("substr(released_on, 1, 4)")).sort.reverse
  end

  private
    def no_repeated_credits
      kept = credits.reject(&:marked_for_destruction?)
      errors.add :credits, :taken if kept.uniq { |credit| [ credit.creator_id, credit.role ] }.size < kept.size
    end

    def searchable_words
      [ title, reading ]
    end
end
