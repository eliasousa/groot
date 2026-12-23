# frozen_string_literal: true

class Holding < ApplicationRecord
  belongs_to :portfolio

  attribute :quantity, LocalizedDecimal.new(precision: 18, scale: 8)
  attribute :price, LocalizedDecimal.new(precision: 18, scale: 8)
  attribute :amount, LocalizedDecimal.new(precision: 15, scale: 2)

  normalizes :name, :institution, with: -> { it.squish }
  before_validation :upcase_ticker, :zero_what_was_left_blank

  validates :asset_class_key, inclusion: { in: AssetClass::ALL.keys }
  validates :name, presence: true,
                   uniqueness: { scope: %i[portfolio_id asset_class_key institution], case_sensitive: false }
  validates :quantity, :amount, written_number: true
  validates :price, written_number: { positive: true }

  delegate :fixed_income?, :in_dollars?, to: :asset_class, allow_nil: true

  def asset_class
    AssetClass.find(asset_class_key)
  end

  # In reais, or nil while something it depends on is unknown.
  def value
    return amount if fixed_income?

    quantity * price_in_reais if quantity && price_in_reais
  end

  def price_in_reais
    return price unless in_dollars?

    price * portfolio.dollar_rate if price && portfolio.dollar_rate
  end

  # What has to be typed for the holding to have a price in reais.
  def missing_for_price
    return if fixed_income? || price_in_reais

    price ? :dollar_rate : :price
  end

  private

  def upcase_ticker
    self.name = name.upcase if name && !fixed_income?
  end

  def zero_what_was_left_blank
    self.quantity = 0 if quantity_before_type_cast.blank?
    self.amount = 0 if amount_before_type_cast.blank?
  end
end
