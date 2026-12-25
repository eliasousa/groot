# frozen_string_literal: true

# The seven classes a portfolio is divided into. They are fixed, so they live in the code. `decimals` is how finely each
# one is bought: whole shares, fractions of them, or cents.
class AssetClass < Data.define(:key, :fixed_income, :in_dollars, :symbol, :questionnaire, :decimals)
  ALL = [
    new(key: "national_stocks", fixed_income: false, in_dollars: false, symbol: "%s.SA", questionnaire: "stocks", decimals: 0),
    new(key: "international_stocks", fixed_income: false, in_dollars: true, symbol: "%s", questionnaire: "stocks", decimals: 4),
    new(key: "real_estate_funds", fixed_income: false, in_dollars: false, symbol: "%s.SA", questionnaire: "real_estate", decimals: 0),
    new(key: "reits", fixed_income: false, in_dollars: true, symbol: "%s", questionnaire: "real_estate", decimals: 4),
    new(key: "crypto", fixed_income: false, in_dollars: false, symbol: "%s-USD", questionnaire: nil, decimals: 8),
    new(key: "fixed_income", fixed_income: true, in_dollars: false, symbol: nil, questionnaire: nil, decimals: 2),
    new(key: "international_fixed_income", fixed_income: true, in_dollars: false, symbol: nil, questionnaire: nil, decimals: 2)
  ].index_by(&:key).freeze

  alias_method :fixed_income?, :fixed_income
  alias_method :in_dollars?, :in_dollars

  def self.all = ALL.values

  def self.find(key) = ALL[key]

  def goal_name = "#{key}_goal"

  def name = I18n.t(key, scope: :asset_classes)

  # What `Quotes` calls a ticker of the class. Where Americans write BRK.B, it writes BRK-B.
  def symbol_for(ticker) = format(symbol, ticker.tr(".", "-"))

  # Graham's formula is for companies, and the source of what they earn is only reliable for the ones listed in Brazil.
  def fair_priced? = key == "national_stocks"

  def quoted_in_dollars? = !symbol.end_with?(".SA")
end
