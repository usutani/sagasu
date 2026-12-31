# A work can come out more than once. Works keep the first date for sorting.
class CreateWorkReleases < ActiveRecord::Migration[8.1]
  def up
    create_table :work_releases do |t|
      t.references :work, null: false, foreign_key: true
      t.string :released_on, null: false, index: true
      t.string :release_type
      t.string :label
      t.timestamps
    end

    execute <<~SQL
      INSERT INTO work_releases (work_id, released_on, release_type, created_at, updated_at)
      SELECT id, released_on, release_type, created_at, updated_at FROM works WHERE released_on IS NOT NULL
    SQL

    remove_column :works, :release_type
  end

  def down
    add_column :works, :release_type, :string

    execute <<~SQL
      UPDATE works SET release_type =
        (SELECT release_type FROM work_releases WHERE work_id = works.id ORDER BY released_on, id LIMIT 1)
    SQL

    drop_table :work_releases
  end
end
