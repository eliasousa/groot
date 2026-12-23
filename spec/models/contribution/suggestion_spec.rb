# frozen_string_literal: true

require "rails_helper"

RSpec.describe Contribution::Suggestion do
  let(:portfolio) { create_worked_example }

  def suggest(amount, mode: "auvp", **options)
    portfolio.contributions.new(amount:, mode:, **options).tap(&:suggest)
  end

  def bought(contribution)
    contribution.purchases.to_h { [it.name, it.quantity ? [it.quantity, it.cost] : it.cost] }
  end

  def holding(name) = portfolio.holdings.find { it.name == name }

  def d(number) = BigDecimal(number)

  describe "the worked example" do
    it "buys the best of each class in the AUVP mode" do
      contribution = suggest("5.000")

      expect(bought(contribution)).to eq(
        "LOGI11" => [17, 2_550], "ACAO3" => [27, 1_080], "TECH" => [d("0.6641"), d("717.23")],
        "REIT" => [d("0.8656"), d("257.09")], "Tesouro" => d("234.60"), "BTC" => [d("0.0000782"), d("39.10")]
      )
      expect(contribution).to have_attributes(leftover: d("121.98"), notices: [])
    end

    it "divides among all of them in the proportional mode" do
      contribution = suggest("5.000", mode: "proportional")

      expect(bought(contribution)).to eq(
        "LOGI11" => [16, 2_400], "ACAO3" => [28, 1_120], "TECH" => [d("0.6641"), d("717.23")],
        "REIT" => [d("0.8656"), d("257.09")], "Tesouro" => d("234.60"), "SHOP11" => [2, 200],
        "BTC" => [d("0.0000782"), d("39.10")]
      )
      expect(contribution).to have_attributes(leftover: d("31.98"), notices: [])
    end

    it "shows how the portfolio will be, and changes nothing in it" do
      contribution = suggest("5.000")

      after = contribution.percentages_after.transform_keys(&:key).transform_values { it.round(1) }
      expect(after).to include("real_estate_funds" => d("19.8"), "fixed_income" => d("30.1"))
      expect(after.values.sum).to be_within(0.2).of(100)
      expect(portfolio).not_to be_changed
      expect(Contribution.count).to eq(0)
    end
  end

  Contribution::MODES.each do |mode|
    context "with the #{mode} mode" do
      it "never spends more than the amount, whatever it is" do
        ["0,01", "0,07", "1", "33,33", "149,99", "150", "777,77", "12.345,67", "1.000.000"].each do |amount|
          contribution = suggest(amount, mode:)

          expect(contribution.leftover).to be >= 0, "#{amount} left #{contribution.leftover}"
          expect(contribution.purchases.map(&:cost)).to all(be_positive)
        end
      end

      it "says why a class got nothing and goes on with the others" do
        portfolio.holdings.select { it.asset_class_key == "real_estate_funds" }.each { it.update!(paused: true) }
        portfolio.update!(crypto_goal: 0, international_fixed_income_goal: 5)

        contribution = suggest("5.000", mode:)

        expect(contribution.notices.map { [it.reason, it.asset_class.key, it.holdings.map(&:name)] }).to contain_exactly(
          [:nobody, "real_estate_funds", %w[LOGI11 SHOP11]], [:nobody, "international_fixed_income", []]
        )
        expect(bought(contribution).keys).to include("ACAO3", "TECH")
      end

      it "says when the part of a class doesn't pay for one unit" do
        holding("LOGI11").update!(manual_price: "4.000", quantity: "0,75")
        holding("SHOP11").update!(paused: true)

        contribution = suggest("5.000", mode:)

        expect(contribution.notices.map { [it.reason, it.asset_class.key] }).to eq([[:unit_too_expensive, "real_estate_funds"]])
        expect(contribution.purchases).to be_present
      end

      it "takes in the holdings with none yet only when asked to" do
        holding("TECH").update!(quantity: 0)

        expect(bought(suggest("5.000", mode:))).not_to include("TECH")
        expect(bought(suggest("5.000", mode:, accept_empty: true))).to include("TECH")
      end
    end
  end

  it "breaks a tie in the AUVP mode with who is furthest from the ideal" do
    score_holding(holding("BANCO4"), 9)

    expect(bought(suggest("5.000"))).to include("ACAO3").and exclude("BANCO4")
  end

  it "stops at the first class when the money ends there" do
    contribution = suggest("150")

    expect(bought(contribution)).to eq("LOGI11" => [1, 150])
    expect(contribution).to have_attributes(leftover: 0, notices: [])
  end

  it "gives the part of a class where nobody can receive to the others, up to their goals" do
    portfolio.holdings.select { it.asset_class_key == "real_estate_funds" }.each { it.update!(paused: true) }

    contribution = suggest("5.000", mode: "proportional")

    expect(bought(contribution)["Tesouro"]).to eq(d("234.60"))
    expect(contribution.leftover).to be_within(100).of(d("2656.40"))
  end
end
