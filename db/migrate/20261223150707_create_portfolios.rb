# frozen_string_literal: true

class CreatePortfolios < ActiveRecord::Migration[8.1]
  def change
    create_table :portfolios do |t|
      t.decimal :dollar_rate, precision: 10, scale: 4

      t.timestamps
    end
  end
end
