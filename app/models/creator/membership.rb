# 所属: a stretch of time someone spent in a group. Rejoining is simply another membership.
# The member may be a group too, as with a unit inside a larger one.
class Creator::Membership < ApplicationRecord
  include DateRanged

  belongs_to :group, class_name: "Creator", inverse_of: :memberships
  belongs_to :member, class_name: "Creator", inverse_of: :affiliations, touch: true

  normalizes :role, with: -> { _1.strip.presence }

  validate :member_is_not_the_group
  validate :member_is_kept, if: :member_id_changed?

  private
    def member_is_kept
      errors.add :member, :trashed if member&.trashed?
    end

    def member_is_not_the_group
      errors.add :member, :same_as_group if member && member == group
    end
end
