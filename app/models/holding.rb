# frozen_string_literal: true

class Holding < ApplicationRecord
  belongs_to :portfolio

  attribute :quantity, LocalizedDecimal.new(precision: 18, scale: 8)
  attribute :price, LocalizedDecimal.new(precision: 18, scale: 8)
  attribute :manual_price, LocalizedDecimal.new(precision: 18, scale: 8)
  attribute :amount, LocalizedDecimal.new(precision: 15, scale: 2)

  normalizes :name, :institution, with: -> { it.squish }
  before_validation :upcase_ticker, :zero_what_was_left_blank
  before_update :forget_price, if: :name_changed?

  validates :asset_class_key, inclusion: { in: AssetClass::ALL.keys }
  validates :name, presence: true,
                   uniqueness: { scope: %i[portfolio_id asset_class_key institution], case_sensitive: false }
  validates :quantity, :amount, written_number: true
  validates :price, :manual_price, written_number: { positive: true }

  delegate :fixed_income?, :in_dollars?, to: :asset_class, allow_nil: true

  def asset_class
    AssetClass.find(asset_class_key)
  end

  def symbol
    asset_class.symbol_for(name)
  end

  # The price typed by hand stands in for the one fetched until it is cleared.
  def current_price
    manual_price || price
  end

  def never_quoted?
    !fixed_income? && price_updated_at.nil? && price_error.nil?
  end

  # In reais, or nil while something it depends on is unknown.
  def value
    return amount if fixed_income?

    quantity * price_in_reais if quantity && price_in_reais
  end

  def price_in_reais
    return current_price unless in_dollars?

    current_price * portfolio.dollar_rate if current_price && portfolio.dollar_rate
  end

  # What has to be typed for the holding to have a price in reais.
  def missing_for_price
    return if fixed_income? || price_in_reais

    current_price ? :dollar_rate : :price
  end

  private

  def upcase_ticker
    self.name = name.upcase if name && !fixed_income?
  end

  # It was another ticker's.
  def forget_price
    assign_attributes(price: nil, price_updated_at: nil, price_error: nil)
  end

  def zero_what_was_left_blank
    self.quantity = 0 if quantity_before_type_cast.blank?
    self.amount = 0 if amount_before_type_cast.blank?
  end
end
