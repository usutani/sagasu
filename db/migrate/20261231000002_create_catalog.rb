# Dates in the catalog are strings holding a year, a month or a day
# ("2024", "2024-05", "2024-05-12"), so they sort as text. See PartialDate.
class CreateCatalog < ActiveRecord::Migration[8.1]
  def change
    create_table :creators do |t|
      t.string :kind, null: false, default: "person"
      t.string :name, null: false
      t.string :reading
      t.string :occupation
      t.text :note
      t.text :search_text, null: false, default: ""
      t.references :editor, foreign_key: { to_table: :users }
      t.string :edited_via
      t.timestamps
    end

    create_table :creator_names do |t|
      t.references :creator, null: false, foreign_key: true
      t.string :name, null: false
      t.string :reading
      t.string :started_on
      t.string :ended_on
      t.string :note
      t.timestamps
    end

    create_table :creator_periods do |t|
      t.references :creator, null: false, foreign_key: true
      t.string :started_on, null: false
      t.string :ended_on
      t.string :ending
      t.string :note
      t.timestamps
    end

    create_table :works do |t|
      t.string :title, null: false
      t.string :reading
      t.string :kind, null: false, default: "other", index: true
      t.string :released_on, index: true
      t.string :release_type
      t.text :note
      t.text :search_text, null: false, default: ""
      t.references :editor, foreign_key: { to_table: :users }
      t.string :edited_via
      t.timestamps
    end

    create_table :credits do |t|
      t.references :work, null: false, foreign_key: true
      t.references :creator, null: false, foreign_key: true
      t.references :name, foreign_key: { to_table: :creator_names }
      t.string :role
      t.timestamps
    end

    create_table :links do |t|
      t.references :linkable, null: false, polymorphic: true
      t.string :url, null: false
      t.string :label
      t.timestamps
    end
  end
end
