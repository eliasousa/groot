# frozen_string_literal: true

class AddPriceUpdatesToHoldingsAndPortfolios < ActiveRecord::Migration[8.1]
  def change
    change_table :holdings, bulk: true do |t|
      t.decimal :manual_price, precision: 18, scale: 8
      t.datetime :price_updated_at
      t.string :price_error
    end

    change_table :portfolios, bulk: true do |t|
      t.datetime :prices_checked_at
      t.datetime :dollar_rate_updated_at
      t.string :dollar_rate_error
    end
  end
end
