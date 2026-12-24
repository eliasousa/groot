# frozen_string_literal: true

class CreateBudgetPlans < ActiveRecord::Migration[8.1]
  def change
    create_table :budget_plans do |t|
      t.date :starts_on, null: false, index: { unique: true }

      t.timestamps
    end
  end
end
