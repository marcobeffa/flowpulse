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

ActiveRecord::Schema[8.0].define(version: 2025_09_02_051513) do
  create_table "list_items", force: :cascade do |t|
    t.string "title", null: false
    t.text "content"
    t.integer "position", default: 0
    t.string "ancestry"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "expanded", default: false
    t.integer "link_item_id"
    t.boolean "link", default: false
    t.string "slug"
    t.string "text_color", default: "#374151"
    t.string "background_color", default: "#ffffff"
    t.integer "type_item", default: 1, null: false
    t.json "meta", default: {}, null: false
    t.integer "user_id"
    t.index ["ancestry"], name: "index_list_items_on_ancestry"
    t.index ["link_item_id"], name: "index_list_items_on_link_item_id"
    t.index ["meta"], name: "index_list_items_on_meta"
    t.index ["position"], name: "index_list_items_on_position"
    t.index ["slug"], name: "index_list_items_on_slug", unique: true
    t.index ["user_id"], name: "index_list_items_on_user_id"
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
    t.string "first_name"
    t.string "last_name"
    t.string "email_address", null: false
    t.string "prefix_tel"
    t.string "tel"
    t.string "password_digest", null: false
    t.string "session_token", null: false
    t.integer "active_brand_list_item_id"
    t.datetime "last_sign_in_at"
    t.integer "sign_in_count", default: 0, null: false
    t.boolean "admin", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
    t.index ["prefix_tel", "tel"], name: "index_users_on_prefix_tel_and_tel", unique: true
    t.index ["session_token"], name: "index_users_on_session_token", unique: true
  end

  add_foreign_key "list_items", "users"
  add_foreign_key "sessions", "users"
end
