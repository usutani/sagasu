class AddTrashedAtToCreatorsAndWorks < ActiveRecord::Migration[8.1]
  def change
    add_column :creators, :trashed_at, :datetime
    add_column :works, :trashed_at, :datetime
    add_index :creators, :trashed_at
    add_index :works, :trashed_at
  end
end
