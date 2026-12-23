# frozen_string_literal: true

require "rails_helper"

RSpec.describe Portfolio do
  it { is_expected.to have_many(:holdings).dependent(:destroy) }

  it "is only one" do
    portfolio = described_class.current

    expect(portfolio).to be_persisted
    expect(described_class.current).to eq(portfolio)
  end

  it "refuses a dollar that isn't a price" do
    expect(build(:portfolio, dollar_rate: "0")).not_to be_valid
    expect(build(:portfolio, dollar_rate: "cinco")).not_to be_valid
    expect(build(:portfolio, dollar_rate: "")).to be_valid
  end

  describe "the portfolio of the worked example" do
    let(:portfolio) { create(:portfolio, dollar_rate: "5,40") }

    before do
      [
        ["national_stocks", "ACAO3", "100", "40"], ["national_stocks", "BANCO4", "150", "30"],
        ["national_stocks", "RISCO3", "50", "12"], ["international_stocks", "TECH", "5", "200"],
        ["real_estate_funds", "LOGI11", "20", "150"], ["real_estate_funds", "SHOP11", "25", "100"],
        ["reits", "REIT", "6", "55"], ["crypto", "BTC", "0,004", "500.000"]
      ].each do |asset_class_key, name, quantity, price|
        create(:holding, portfolio:, asset_class_key:, name:, quantity:, price:)
      end
      create(:holding, :fixed_income, portfolio:, name: "Tesouro", amount: "12.000")
      portfolio.reload
    end

    it "is worth R$ 35.782,00" do
      expect(portfolio.value).to eq(35_782)
    end

    it "groups the holdings by class, in the classes' order and by name" do
      expect(portfolio.holdings_by_class.map { |asset_class, holdings| [asset_class.key, holdings.map(&:name)] }).to eq(
        [
          ["national_stocks", %w[ACAO3 BANCO4 RISCO3]], ["international_stocks", %w[TECH]],
          ["real_estate_funds", %w[LOGI11 SHOP11]], ["reits", %w[REIT]], ["crypto", %w[BTC]],
          ["fixed_income", %w[Tesouro]]
        ]
      )
    end

    it "tells what each class is worth and its part of the whole" do
      stocks = portfolio.value_of(portfolio.holdings_by_class.first.last)

      expect(stocks).to eq(9_100)
      expect(portfolio.percentage_of(stocks).round(2)).to eq(BigDecimal("25.43"))
    end
  end

  it "leaves an holding without a price out of the total" do
    portfolio = create(:portfolio)
    create(:holding, portfolio:, quantity: "10", price: "5")
    create(:holding, portfolio:, price: nil)

    expect(portfolio.value).to eq(50)
  end

  it "has no parts while it is worth nothing" do
    expect(create(:portfolio).percentage_of(0)).to eq(0)
  end
end
