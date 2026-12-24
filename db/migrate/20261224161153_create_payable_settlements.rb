# frozen_string_literal: true

class CreatePayableSettlements < ActiveRecord::Migration[8.1]
  def change
    create_table :payable_settlements do |t|
      t.references :payable, null: false, foreign_key: true, index: false
      t.date :month, null: false

      t.timestamps
    end
    add_index :payable_settlements, [:payable_id, :month], unique: true
  end
end
