module DateRanged
  extend ActiveSupport::Concern

  included do
    normalizes :started_on, :ended_on, with: -> { PartialDate.normalize(_1) }
    validates :started_on, :ended_on, partial_date: true, allow_nil: true
    validate :ended_after_started
  end

  def cover?(date)
    PartialDate.cover?(started_on, ended_on, date)
  end

  private
    def ended_after_started
      if PartialDate.valid?(started_on) && PartialDate.valid?(ended_on) && PartialDate.compare(ended_on, started_on).negative?
        errors.add :ended_on, :before_start
      end
    end
end
