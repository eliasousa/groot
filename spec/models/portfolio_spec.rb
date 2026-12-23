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
    let(:portfolio) { create_worked_example }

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

  describe "the goals of the worked example" do
    let(:portfolio) { create_worked_example }

    def holding(name) = portfolio.holdings.find { it.name == name }

    it "divides the goal of a class by the positive scores in it" do
      ideals = %w[ACAO3 BANCO4 RISCO3 TECH].map { portfolio.ideal_percentage_of(holding(it)).round(2) }

      expect(ideals).to eq([BigDecimal("16.07"), BigDecimal("8.93"), 0, 15])
    end

    it "tells what to buy, what can wait and what is out" do
      expect(portfolio.holdings.to_h { [it.name, portfolio.standing_of(it)] }).to eq(
        "ACAO3" => :buy, "BANCO4" => :wait, "RISCO3" => :out, "TECH" => :wait, "LOGI11" => :buy, "SHOP11" => :wait,
        "REIT" => :buy, "BTC" => :wait, "Tesouro" => :wait
      )
    end

    it "leaves the part of a paused holding to the others" do
      holding("ACAO3").update!(paused: true)

      expect(portfolio.ideal_percentage_of(holding("BANCO4"))).to eq(25)
    end

    it "shows the classes with holdings or a goal" do
      portfolio.update!(fixed_income_goal: 20, international_fixed_income_goal: 10)

      percentages = portfolio.percentages_by_class.transform_keys(&:key).transform_values { it.round(1) }
      expect(percentages).to include("fixed_income" => BigDecimal("33.5"), "international_fixed_income" => 0)
    end
  end

  it "can't tell what to buy while there are no goals" do
    portfolio = create(:portfolio)
    holding = create(:holding, portfolio:, typed_score: 3, asset_class_key: "crypto")

    expect(portfolio.standing_of(holding)).to be_nil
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
