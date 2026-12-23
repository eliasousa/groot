# frozen_string_literal: true

class AddScoresAndGoals < ActiveRecord::Migration[8.1]
  CLASSES = %w[
    national_stocks international_stocks real_estate_funds reits crypto fixed_income international_fixed_income
  ].freeze

  def change
    add_column :holdings, :typed_score, :integer

    change_table :portfolios, bulk: true do |t|
      CLASSES.each { t.integer :"#{it}_goal", null: false, default: 0 }
    end
  end
end
