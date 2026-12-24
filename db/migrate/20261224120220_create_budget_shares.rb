# frozen_string_literal: true

class CreateBudgetShares < ActiveRecord::Migration[8.1]
  def change
    create_table :budget_shares do |t|
      t.references :budget_plan, null: false, foreign_key: true, index: false
      t.references :category, null: false, foreign_key: true
      t.integer :percent, null: false

      t.timestamps

      t.index %i[budget_plan_id category_id], unique: true
    end
  end
end
