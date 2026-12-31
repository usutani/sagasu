class CreateUsersAndAccess < ActiveRecord::Migration[8.1]
  def change
    create_table :accounts do |t|
      t.string :join_code, null: false
      t.integer :singleton_guard, null: false, default: 0, index: { unique: true }
      t.timestamps
    end

    create_table :users do |t|
      t.string :name, null: false
      t.string :email_address, null: false, index: { unique: true }
      t.string :password_digest, null: false
      t.string :role, null: false, default: "member"
      t.timestamps
    end

    create_table :sessions do |t|
      t.references :user, null: false, foreign_key: true
      t.string :ip_address
      t.string :user_agent
      t.timestamps
    end

    create_table :access_tokens do |t|
      t.references :user, null: false, foreign_key: true
      t.string :name, null: false
      t.string :token_digest, null: false, index: { unique: true }
      t.string :permission, null: false, default: "read"
      t.datetime :last_used_at
      t.timestamps
    end
  end
end
