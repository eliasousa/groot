# frozen_string_literal: true

class CreateHoldings < ActiveRecord::Migration[8.1]
  def change
    create_table :holdings do |t|
      t.references :portfolio, null: false, foreign_key: true, index: false
      t.string :asset_class_key, null: false
      t.string :name, null: false
      t.string :institution, null: false, default: ""
      t.decimal :quantity, precision: 18, scale: 8, null: false, default: 0
      t.decimal :price, precision: 18, scale: 8
      t.decimal :amount, precision: 15, scale: 2, null: false, default: 0
      t.boolean :paused, null: false, default: false

      t.timestamps

      t.index %i[portfolio_id asset_class_key name institution], unique: true
    end
  end
end
