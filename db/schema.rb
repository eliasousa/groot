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

ActiveRecord::Schema[8.1].define(version: 2026_12_23_201419) do
  create_table "holdings", force: :cascade do |t|
    t.integer "portfolio_id", null: false
    t.string "asset_class_key", null: false
    t.string "name", null: false
    t.string "institution", default: "", null: false
    t.decimal "quantity", precision: 18, scale: 8, default: "0.0", null: false
    t.decimal "price", precision: 18, scale: 8
    t.decimal "amount", precision: 15, scale: 2, default: "0.0", null: false
    t.boolean "paused", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "manual_price", precision: 18, scale: 8
    t.datetime "price_updated_at"
    t.string "price_error"
    t.index ["portfolio_id", "asset_class_key", "name", "institution"], name: "idx_on_portfolio_id_asset_class_key_name_institutio_4eee59e83d", unique: true
  end

  create_table "portfolios", force: :cascade do |t|
    t.decimal "dollar_rate", precision: 10, scale: 4
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "prices_checked_at"
    t.datetime "dollar_rate_updated_at"
    t.string "dollar_rate_error"
  end

  add_foreign_key "holdings", "portfolios"
end
