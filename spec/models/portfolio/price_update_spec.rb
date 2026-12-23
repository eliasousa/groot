# frozen_string_literal: true

require "rails_helper"

RSpec.describe Portfolio::PriceUpdate do
  let(:portfolio) { create(:portfolio) }
  let!(:stock) { create(:holding, portfolio:, name: "PETR3", price: "40") }

  before { freeze_time }

  it "updates the dollar and the prices, each in the currency of its class" do
    foreign = create(:holding, :international, portfolio:, name: "BRK.B", price: nil)
    crypto = create(:holding, portfolio:, asset_class_key: "crypto", name: "BTC")
    small = create(:holding, portfolio:, asset_class_key: "crypto", name: "SHIB")
    bond = create(:holding, :fixed_income, portfolio:)
    stub_quotes("BRL=X" => 5.6479, "PETR3.SA" => 46.125, "BRK-B" => 586.09, "BTC-USD" => 47_000, "SHIB-USD" => 0.00001)

    expect(portfolio.reload.update_prices).to be(true)

    expect(portfolio.reload).to have_attributes(
      dollar_rate: BigDecimal("5.6479"), dollar_rate_updated_at: Time.current, prices_checked_at: Time.current
    )
    expect(stock.reload).to have_attributes(price: BigDecimal("46.13"), price_updated_at: Time.current, price_error: nil)
    expect(foreign.reload.price).to eq(BigDecimal("586.09"))
    expect(crypto.reload.price).to eq(BigDecimal("265451.3"))
    expect(small.reload.price).to eq(BigDecimal("0.00005648"))
    expect(bond.reload).to have_attributes(price: nil, price_error: nil)
  end

  it "keeps the price of a ticker that wasn't found, and says so until it is" do
    stub_quotes("BRL=X" => 5.5)
    expect(portfolio.update_prices).to be(true)
    expect(stock.reload).to have_attributes(price: 40, price_updated_at: nil, price_error: "unknown")

    stub_quotes("BRL=X" => 5.5, "PETR3.SA" => 41)
    portfolio.reload.update_prices
    expect(stock.reload).to have_attributes(price: 41, price_error: nil)
  end

  it "keeps every price when none could be fetched" do
    stub_quotes_unavailable

    expect(portfolio.update_prices).to be(false)
    expect(portfolio.reload).to have_attributes(
      dollar_rate: BigDecimal("5.4"), dollar_rate_error: "unavailable", prices_checked_at: Time.current
    )
    expect(stock.reload).to have_attributes(price: 40, price_error: "unavailable")
  end

  it "can't price crypto while the dollar was never known" do
    portfolio.update!(dollar_rate: nil)
    crypto = create(:holding, portfolio:, asset_class_key: "crypto", name: "BTC", price: nil)
    stub_quotes("BTC-USD" => 47_000)

    portfolio.reload.update_prices

    expect(crypto.reload.price).to be_nil
  end

  describe "when the prices are old" do
    it "is after a while, and while a holding was never quoted" do
      expect(portfolio.reload).to be_prices_stale

      stub_quotes("BRL=X" => 5.5, "PETR3.SA" => 41)
      portfolio.update_prices
      expect(portfolio.reload).not_to be_prices_stale

      create(:holding, portfolio:)
      expect(portfolio.reload).to be_prices_stale

      portfolio.update_prices
      expect(portfolio.reload).not_to be_prices_stale

      travel 16.minutes
      expect(portfolio).to be_prices_stale
    end

    it "is never with only fixed income" do
      portfolio = create(:portfolio)
      create(:holding, :fixed_income, portfolio:)

      expect(portfolio).not_to be_prices_stale
    end
  end
end
