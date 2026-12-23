# frozen_string_literal: true

# The seven classes a portfolio is divided into. They are fixed, so they live in the code.
class AssetClass < Data.define(:key, :fixed_income, :in_dollars)
  ALL = [
    new(key: "national_stocks", fixed_income: false, in_dollars: false),
    new(key: "international_stocks", fixed_income: false, in_dollars: true),
    new(key: "real_estate_funds", fixed_income: false, in_dollars: false),
    new(key: "reits", fixed_income: false, in_dollars: true),
    new(key: "crypto", fixed_income: false, in_dollars: false),
    new(key: "fixed_income", fixed_income: true, in_dollars: false),
    new(key: "international_fixed_income", fixed_income: true, in_dollars: false)
  ].index_by(&:key).freeze

  alias_method :fixed_income?, :fixed_income
  alias_method :in_dollars?, :in_dollars

  def self.all = ALL.values

  def self.find(key) = ALL[key]

  def name = I18n.t(key, scope: :asset_classes)
end
