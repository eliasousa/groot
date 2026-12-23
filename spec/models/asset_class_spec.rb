# frozen_string_literal: true

require "rails_helper"

RSpec.describe AssetClass do
  it "has the seven classes, in order" do
    expect(described_class.all.map(&:name)).to eq(
      [
        "Ações nacionais", "Ações internacionais", "Fundos imobiliários", "REITs", "Criptomoedas", "Renda fixa",
        "Renda fixa internacional"
      ]
    )
  end

  it "prices only international stocks and REITs in dollars" do
    expect(described_class.all.select(&:in_dollars?).map(&:key)).to eq(%w[international_stocks reits])
  end

  it "knows what the source of prices calls a ticker" do
    symbols = {
      "national_stocks" => "PETR3", "real_estate_funds" => "HGLG11", "international_stocks" => "BRK.B",
      "reits" => "O", "crypto" => "BTC"
    }.map { |key, ticker| described_class.find(key).symbol_for(ticker) }

    expect(symbols).to eq(%w[PETR3.SA HGLG11.SA BRK-B O BTC-USD])
  end

  it "tells fixed income apart" do
    expect(described_class.all.select(&:fixed_income?).map(&:key)).to eq(%w[fixed_income international_fixed_income])
  end

  it "finds a class by its key" do
    expect(described_class.find("crypto").name).to eq("Criptomoedas")
    expect(described_class.find("gold")).to be_nil
  end
end
