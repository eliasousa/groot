# frozen_string_literal: true

class CreatePayables < ActiveRecord::Migration[8.1]
  def change
    create_table :payables do |t|
      t.string :description, null: false
      t.integer :amount_cents, null: false
      t.integer :due_day, null: false
      t.string :bank_text

      t.timestamps
    end
  end
end
