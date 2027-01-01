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

ActiveRecord::Schema[8.1].define(version: 2027_01_01_155856) do
  create_table "accounts", force: :cascade do |t|
    t.integer "bank_connection_id"
    t.string "kind", null: false
    t.string "name", null: false
    t.string "last4"
    t.string "external_id"
    t.integer "balance_cents"
    t.date "due_on"
    t.date "review_since"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "ofx_key"
    t.index ["bank_connection_id"], name: "index_accounts_on_bank_connection_id"
    t.index ["external_id"], name: "index_accounts_on_external_id", unique: true
  end

  create_table "answers", force: :cascade do |t|
    t.integer "holding_id", null: false
    t.integer "question_id", null: false
    t.boolean "yes", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["holding_id", "question_id"], name: "index_answers_on_holding_id_and_question_id", unique: true
    t.index ["question_id"], name: "index_answers_on_question_id"
  end

  create_table "bank_accesses", force: :cascade do |t|
    t.string "name", null: false
    t.string "client_id"
    t.text "client_secret"
    t.boolean "sample", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "bank_connections", force: :cascade do |t|
    t.integer "bank_access_id", null: false
    t.string "item_id", null: false
    t.string "bank_name"
    t.string "status"
    t.datetime "bank_updated_at"
    t.datetime "checked_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["bank_access_id"], name: "index_bank_connections_on_bank_access_id"
    t.index ["item_id"], name: "index_bank_connections_on_item_id", unique: true
  end

  create_table "bills", force: :cascade do |t|
    t.integer "account_id", null: false
    t.string "external_id", null: false
    t.date "due_on", null: false
    t.integer "total_cents", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_bills_on_account_id"
    t.index ["external_id"], name: "index_bills_on_external_id", unique: true
  end

  create_table "budget_adjustments", force: :cascade do |t|
    t.integer "category_id", null: false
    t.date "month", null: false
    t.integer "amount_cents", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category_id"], name: "index_budget_adjustments_on_category_id"
    t.index ["month", "category_id"], name: "index_budget_adjustments_on_month_and_category_id", unique: true
  end

  create_table "budget_plans", force: :cascade do |t|
    t.date "starts_on", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["starts_on"], name: "index_budget_plans_on_starts_on", unique: true
  end

  create_table "budget_shares", force: :cascade do |t|
    t.integer "budget_plan_id", null: false
    t.integer "category_id", null: false
    t.integer "percent", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["budget_plan_id", "category_id"], name: "index_budget_shares_on_budget_plan_id_and_category_id", unique: true
    t.index ["category_id"], name: "index_budget_shares_on_category_id"
  end

  create_table "categories", force: :cascade do |t|
    t.integer "parent_id"
    t.string "name", null: false
    t.string "kind", null: false
    t.string "key"
    t.datetime "archived_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_categories_on_key", unique: true
    t.index ["parent_id"], name: "index_categories_on_parent_id"
  end

  create_table "contributions", force: :cascade do |t|
    t.integer "portfolio_id", null: false
    t.decimal "amount", precision: 15, scale: 2, null: false
    t.boolean "accept_empty", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "token"
    t.index ["portfolio_id"], name: "index_contributions_on_portfolio_id"
    t.index ["token"], name: "index_contributions_on_token", unique: true
  end

  create_table "entries", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "bill_id"
    t.integer "category_id"
    t.string "external_id"
    t.string "provider_id"
    t.string "organizze_id"
    t.string "description", null: false
    t.string "name_key", null: false
    t.integer "amount_cents", null: false
    t.date "occurred_on", null: false
    t.date "counted_on", null: false
    t.string "card_last4"
    t.integer "installment"
    t.integer "installments"
    t.date "purchased_on"
    t.date "bill_month"
    t.string "operation_type"
    t.datetime "missing_since"
    t.datetime "confirmed_at"
    t.datetime "learned_at"
    t.boolean "forgotten", default: false, null: false
    t.string "proposed_group"
    t.integer "proposed_category_id"
    t.integer "guessed_category_id"
    t.datetime "guessed_at"
    t.boolean "not_transfer", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "ofx_id"
    t.date "repeats_on"
    t.integer "repeat_day"
    t.index ["account_id"], name: "index_entries_on_account_id"
    t.index ["bill_id"], name: "index_entries_on_bill_id"
    t.index ["card_last4", "confirmed_at"], name: "index_entries_on_card_last4_and_confirmed_at"
    t.index ["category_id"], name: "index_entries_on_category_id"
    t.index ["counted_on"], name: "index_entries_on_counted_on"
    t.index ["external_id"], name: "index_entries_on_external_id", unique: true
    t.index ["guessed_category_id"], name: "index_entries_on_guessed_category_id"
    t.index ["name_key", "confirmed_at"], name: "index_entries_on_name_key_and_confirmed_at"
    t.index ["organizze_id"], name: "index_entries_on_organizze_id", unique: true
    t.index ["proposed_category_id"], name: "index_entries_on_proposed_category_id"
    t.index ["repeats_on"], name: "index_entries_on_repeats_on"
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
    t.decimal "earnings_per_share", precision: 18, scale: 8
    t.decimal "book_value_per_share", precision: 18, scale: 8
    t.datetime "fundamentals_updated_at"
    t.decimal "manual_fair_price", precision: 18, scale: 8
    t.index ["portfolio_id", "asset_class_key", "name", "institution"], name: "idx_on_portfolio_id_asset_class_key_name_institutio_4eee59e83d", unique: true
  end

  create_table "payable_settlements", force: :cascade do |t|
    t.integer "payable_id", null: false
    t.date "month", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["payable_id", "month"], name: "index_payable_settlements_on_payable_id_and_month", unique: true
  end

  create_table "payables", force: :cascade do |t|
    t.string "description", null: false
    t.integer "amount_cents", null: false
    t.integer "due_day", null: false
    t.string "bank_text"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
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
    t.string "asset_class_key"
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

  add_foreign_key "accounts", "bank_connections", on_delete: :nullify
  add_foreign_key "answers", "holdings"
  add_foreign_key "answers", "questions"
  add_foreign_key "bank_connections", "bank_accesses"
  add_foreign_key "bills", "accounts"
  add_foreign_key "budget_adjustments", "categories"
  add_foreign_key "budget_shares", "budget_plans"
  add_foreign_key "budget_shares", "categories"
  add_foreign_key "categories", "categories", column: "parent_id"
  add_foreign_key "contributions", "portfolios"
  add_foreign_key "entries", "accounts"
  add_foreign_key "entries", "bills", on_delete: :nullify
  add_foreign_key "entries", "categories"
  add_foreign_key "entries", "categories", column: "guessed_category_id"
  add_foreign_key "entries", "categories", column: "proposed_category_id"
  add_foreign_key "holdings", "portfolios"
  add_foreign_key "payable_settlements", "payables"
  add_foreign_key "purchases", "contributions"
  add_foreign_key "purchases", "holdings", on_delete: :nullify
  add_foreign_key "questions", "portfolios"
end
