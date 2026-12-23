# frozen_string_literal: true

class CreateContributionsAndPurchases < ActiveRecord::Migration[8.1]
  def change
    create_table :contributions do |t|
      t.references :portfolio, null: false, foreign_key: true
      t.decimal :amount, precision: 15, scale: 2, null: false
      t.string :mode, null: false, default: "auvp"
      t.boolean :accept_empty, null: false, default: false
      t.timestamps
    end

    create_table :purchases do |t|
      t.references :contribution, null: false, foreign_key: true
      t.references :holding, foreign_key: { on_delete: :nullify }
      # Unknown in a history imported without the holding.
      t.string :asset_class_key
      t.string :name, null: false
      t.decimal :quantity, precision: 18, scale: 8
      t.decimal :cost, precision: 15, scale: 2, null: false
      t.timestamps
    end
  end
end
