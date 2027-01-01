# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2027_01_01_000002) do
  create_table "access_tokens", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "name", null: false
    t.string "token_digest", null: false
    t.string "permission", default: "read", null: false
    t.datetime "last_used_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["token_digest"], name: "index_access_tokens_on_token_digest", unique: true
    t.index ["user_id"], name: "index_access_tokens_on_user_id"
  end

  create_table "accounts", force: :cascade do |t|
    t.string "join_code", null: false
    t.integer "singleton_guard", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["singleton_guard"], name: "index_accounts_on_singleton_guard", unique: true
  end

  create_table "creator_memberships", force: :cascade do |t|
    t.integer "group_id", null: false
    t.integer "member_id", null: false
    t.string "role"
    t.string "started_on"
    t.string "ended_on"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["group_id"], name: "index_creator_memberships_on_group_id"
    t.index ["member_id"], name: "index_creator_memberships_on_member_id"
  end

  create_table "creator_names", force: :cascade do |t|
    t.integer "creator_id", null: false
    t.string "name", null: false
    t.string "reading"
    t.string "started_on"
    t.string "ended_on"
    t.string "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["creator_id"], name: "index_creator_names_on_creator_id"
  end

  create_table "creator_periods", force: :cascade do |t|
    t.integer "creator_id", null: false
    t.string "started_on", null: false
    t.string "ended_on"
    t.string "ending"
    t.string "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["creator_id"], name: "index_creator_periods_on_creator_id"
  end

  create_table "creators", force: :cascade do |t|
    t.string "kind", default: "person", null: false
    t.string "name", null: false
    t.string "reading"
    t.string "occupation"
    t.text "note"
    t.text "search_text", default: "", null: false
    t.integer "editor_id"
    t.string "edited_via"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "trashed_at"
    t.index ["editor_id"], name: "index_creators_on_editor_id"
    t.index ["trashed_at"], name: "index_creators_on_trashed_at"
  end

  create_table "credits", force: :cascade do |t|
    t.integer "work_id", null: false
    t.integer "creator_id", null: false
    t.integer "name_id"
    t.string "role"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["creator_id"], name: "index_credits_on_creator_id"
    t.index ["name_id"], name: "index_credits_on_name_id"
    t.index ["work_id"], name: "index_credits_on_work_id"
  end

  create_table "links", force: :cascade do |t|
    t.string "linkable_type", null: false
    t.integer "linkable_id", null: false
    t.string "url", null: false
    t.string "label"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["linkable_type", "linkable_id"], name: "index_links_on_linkable"
  end

  create_table "sessions", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "name", null: false
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.string "role", default: "member", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "transfers_count", default: 0, null: false
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
  end

  create_table "work_releases", force: :cascade do |t|
    t.integer "work_id", null: false
    t.string "released_on", null: false
    t.string "release_type"
    t.string "label"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["released_on"], name: "index_work_releases_on_released_on"
    t.index ["work_id"], name: "index_work_releases_on_work_id"
  end

  create_table "works", force: :cascade do |t|
    t.string "title", null: false
    t.string "reading"
    t.string "kind", default: "other", null: false
    t.string "released_on"
    t.text "note"
    t.text "search_text", default: "", null: false
    t.integer "editor_id"
    t.string "edited_via"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "trashed_at"
    t.index ["editor_id"], name: "index_works_on_editor_id"
    t.index ["kind"], name: "index_works_on_kind"
    t.index ["released_on"], name: "index_works_on_released_on"
    t.index ["trashed_at"], name: "index_works_on_trashed_at"
  end

  add_foreign_key "access_tokens", "users"
  add_foreign_key "creator_memberships", "creators", column: "group_id"
  add_foreign_key "creator_memberships", "creators", column: "member_id"
  add_foreign_key "creator_names", "creators"
  add_foreign_key "creator_periods", "creators"
  add_foreign_key "creators", "users", column: "editor_id"
  add_foreign_key "credits", "creator_names", column: "name_id"
  add_foreign_key "credits", "creators"
  add_foreign_key "credits", "works"
  add_foreign_key "sessions", "users"
  add_foreign_key "work_releases", "works"
  add_foreign_key "works", "users", column: "editor_id"
end
