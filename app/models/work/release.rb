# 年月: one occasion the work came out, such as a hardcover and later its paperback.
class Work::Release < ApplicationRecord
  TYPES = %w[ announced released opened broadcast streamed staged ]

  belongs_to :work, inverse_of: :releases, touch: true

  normalizes :released_on, with: -> { PartialDate.normalize(_1) }
  normalizes :release_type, with: -> { _1.presence }
  normalizes :label, with: -> { _1.strip.presence }

  validates :released_on, presence: true
  validates :released_on, partial_date: true, allow_nil: true
  validates :release_type, inclusion: { in: TYPES }, allow_nil: true

  def self.years
    where(work: Work.kept).distinct.pluck(Arel.sql("substr(released_on, 1, 4)")).sort.reverse
  end
end
