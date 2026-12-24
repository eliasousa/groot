# frozen_string_literal: true

class CreateBudgetAdjustments < ActiveRecord::Migration[8.1]
  def change
    create_table :budget_adjustments do |t|
      t.references :category, null: false, foreign_key: true
      t.date :month, null: false
      t.integer :amount_cents, null: false

      t.timestamps

      t.index %i[month category_id], unique: true
    end
  end
end
