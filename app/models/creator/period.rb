# 活動時期: a stretch of activity. A comeback is simply the next period.
class Creator::Period < ApplicationRecord
  include DateRanged

  ENDINGS = %w[ hiatus retirement disbandment death ]

  belongs_to :creator, inverse_of: :periods

  normalizes :ending, with: -> { _1.presence }

  validates :started_on, presence: true
  validates :ending, inclusion: { in: ENDINGS }, allow_nil: true
  validates :ended_on, presence: true, if: :ending?
end
