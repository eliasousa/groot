# frozen_string_literal: true

# The seven classes a portfolio is divided into. They are fixed, so they live in the code.
class AssetClass < Data.define(:key, :fixed_income, :in_dollars, :symbol)
  ALL = [
    new(key: "national_stocks", fixed_income: false, in_dollars: false, symbol: "%s.SA"),
    new(key: "international_stocks", fixed_income: false, in_dollars: true, symbol: "%s"),
    new(key: "real_estate_funds", fixed_income: false, in_dollars: false, symbol: "%s.SA"),
    new(key: "reits", fixed_income: false, in_dollars: true, symbol: "%s"),
    new(key: "crypto", fixed_income: false, in_dollars: false, symbol: "%s-USD"),
    new(key: "fixed_income", fixed_income: true, in_dollars: false, symbol: nil),
    new(key: "international_fixed_income", fixed_income: true, in_dollars: false, symbol: nil)
  ].index_by(&:key).freeze

  alias_method :fixed_income?, :fixed_income
  alias_method :in_dollars?, :in_dollars

  def self.all = ALL.values

  def self.find(key) = ALL[key]

  def name = I18n.t(key, scope: :asset_classes)

  # What `Quotes` calls a ticker of the class. Where Americans write BRK.B, it writes BRK-B.
  def symbol_for(ticker) = format(symbol, ticker.tr(".", "-"))

  def quoted_in_dollars? = !symbol.end_with?(".SA")
end
