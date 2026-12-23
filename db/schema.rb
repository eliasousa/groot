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

ActiveRecord::Schema[8.1].define(version: 2026_12_23_203059) do
  create_table "answers", force: :cascade do |t|
    t.integer "holding_id", null: false
    t.integer "question_id", null: false
    t.boolean "yes", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["holding_id", "question_id"], name: "index_answers_on_holding_id_and_question_id", unique: true
    t.index ["question_id"], name: "index_answers_on_question_id"
  end

  create_table "contributions", force: :cascade do |t|
    t.integer "portfolio_id", null: false
    t.decimal "amount", precision: 15, scale: 2, null: false
    t.string "mode", default: "auvp", null: false
    t.boolean "accept_empty", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "token"
    t.index ["portfolio_id"], name: "index_contributions_on_portfolio_id"
    t.index ["token"], name: "index_contributions_on_token", unique: true
  end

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
    t.integer "typed_score"
    t.index ["portfolio_id", "asset_class_key", "name", "institution"], name: "idx_on_portfolio_id_asset_class_key_name_institutio_4eee59e83d", unique: true
  end

  create_table "portfolios", force: :cascade do |t|
    t.decimal "dollar_rate", precision: 10, scale: 4
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "prices_checked_at"
    t.datetime "dollar_rate_updated_at"
    t.string "dollar_rate_error"
    t.integer "national_stocks_goal", default: 0, null: false
    t.integer "international_stocks_goal", default: 0, null: false
    t.integer "real_estate_funds_goal", default: 0, null: false
    t.integer "reits_goal", default: 0, null: false
    t.integer "crypto_goal", default: 0, null: false
    t.integer "fixed_income_goal", default: 0, null: false
    t.integer "international_fixed_income_goal", default: 0, null: false
  end

  create_table "purchases", force: :cascade do |t|
    t.integer "contribution_id", null: false
    t.integer "holding_id"
    t.string "asset_class_key", null: false
    t.string "name", null: false
    t.decimal "quantity", precision: 18, scale: 8
    t.decimal "cost", precision: 15, scale: 2, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["contribution_id"], name: "index_purchases_on_contribution_id"
    t.index ["holding_id"], name: "index_purchases_on_holding_id"
  end

  create_table "questions", force: :cascade do |t|
    t.integer "portfolio_id", null: false
    t.string "questionnaire", null: false
    t.integer "default_number"
    t.string "criterion", null: false
    t.string "text", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["portfolio_id", "default_number"], name: "index_questions_on_portfolio_id_and_default_number", unique: true
  end

  add_foreign_key "answers", "holdings"
  add_foreign_key "answers", "questions"
  add_foreign_key "contributions", "portfolios"
  add_foreign_key "holdings", "portfolios"
  add_foreign_key "purchases", "contributions"
  add_foreign_key "purchases", "holdings", on_delete: :nullify
  add_foreign_key "questions", "portfolios"
end
