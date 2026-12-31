class CreateCreatorMemberships < ActiveRecord::Migration[8.1]
  def change
    create_table :creator_memberships do |t|
      t.references :group, null: false, foreign_key: { to_table: :creators }
      t.references :member, null: false, foreign_key: { to_table: :creators }
      t.string :role
      t.string :started_on
      t.string :ended_on
      t.timestamps
    end
  end
end
