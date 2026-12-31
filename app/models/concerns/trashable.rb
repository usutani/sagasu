# Trashed records keep all their ties, which show again once restored. Read through "kept" everywhere else.
module Trashable
  extend ActiveSupport::Concern

  included do
    scope :kept, -> { where(trashed_at: nil) }
    scope :trashed, -> { where.not(trashed_at: nil) }
  end

  def trashed?
    trashed_at.present?
  end

  # Neither should fail over data that predates a validation.
  def trash
    self.trashed_at = Time.current
    save!(validate: false)
  end

  def restore
    self.trashed_at = nil
    save!(validate: false)
  end
end
