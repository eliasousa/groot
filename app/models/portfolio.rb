# frozen_string_literal: true

class Portfolio < ApplicationRecord
  has_many :holdings, -> { order(Arel.sql("name COLLATE NOCASE")) }, dependent: :destroy, inverse_of: :portfolio
  accepts_nested_attributes_for :holdings

  attribute :dollar_rate, LocalizedDecimal.new(precision: 10, scale: 4)

  validates :dollar_rate, written_number: { positive: true }

  # The app has one user, so it has one portfolio.
  def self.current
    first || create!
  end

  def value
    value_of(holdings)
  end

  # What a class is worth. A holding without a known price is left out.
  def value_of(holdings)
    holdings.sum(BigDecimal(0)) { it.value || 0 }
  end

  def percentage_of(value)
    total = self.value
    total.zero? ? total : value / total * 100
  end

  # The classes that have holdings, in their fixed order.
  def holdings_by_class
    holdings.group_by(&:asset_class).sort_by { |asset_class, _| AssetClass.all.index(asset_class) }
  end
end
