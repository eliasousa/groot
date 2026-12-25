# frozen_string_literal: true

class AddFairPriceToHoldings < ActiveRecord::Migration[8.1]
  def change
    add_column :holdings, :earnings_per_share, :decimal, precision: 18, scale: 8
    add_column :holdings, :book_value_per_share, :decimal, precision: 18, scale: 8
    add_column :holdings, :fundamentals_updated_at, :datetime
    add_column :holdings, :manual_fair_price, :decimal, precision: 18, scale: 8
  end
end
