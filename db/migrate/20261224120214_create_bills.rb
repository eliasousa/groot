# frozen_string_literal: true

class CreateBills < ActiveRecord::Migration[8.1]
  def change
    create_table :bills do |t|
      t.references :account, null: false, foreign_key: true
      t.string :external_id, null: false, index: { unique: true }
      t.date :due_on, null: false
      t.integer :total_cents, null: false

      t.timestamps
    end
  end
end
