class Credit < ApplicationRecord
  belongs_to :work, inverse_of: :credits, touch: true
  belongs_to :creator
  belongs_to :name, class_name: "Creator::Name", optional: true

  normalizes :role, with: -> { _1.strip.presence }

  validate :creator_is_kept, if: :creator_id_changed?
  validate :name_belongs_to_creator, if: :name

  # As printed on the work, when recorded. Otherwise the name the creator used when it came out.
  def credited_name
    name || creator.name_on(work.released_on)
  end

  private
    def creator_is_kept
      errors.add :creator, :trashed if creator&.trashed?
    end

    def name_belongs_to_creator
      errors.add :name, :invalid unless name.creator_id == creator_id
    end
end
