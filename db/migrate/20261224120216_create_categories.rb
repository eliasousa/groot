# frozen_string_literal: true

class CreateCategories < ActiveRecord::Migration[8.1]
  def change
    create_table :categories do |t|
      t.references :parent, foreign_key: { to_table: :categories }
      t.string :name, null: false
      t.string :kind, null: false
      t.string :key, index: { unique: true }
      t.datetime :archived_at

      t.timestamps
    end
  end
end
