# frozen_string_literal: true

require "rails_helper"

RSpec.describe Holding do
  it { is_expected.to belong_to(:portfolio) }
  it { is_expected.to validate_inclusion_of(:asset_class_key).in_array(AssetClass::ALL.keys) }

  it "needs a name" do
    holding = build(:holding, name: " ")

    expect(holding).not_to be_valid
    expect(holding.errors[:name]).to eq(["informe como o ativo se chama."])
  end

  it "writes tickers in capitals and leaves the names of fixed income as typed" do
    expect(create(:holding, name: " wege3 ").name).to eq("WEGE3")
    expect(create(:holding, :fixed_income, name: "Tesouro  IPCA+").name).to eq("Tesouro IPCA+")
  end

  describe "a name already in the portfolio" do
    let(:holding) { create(:holding, name: "WEGE3") }

    it "is refused in the same class" do
      repeated = build(:holding, portfolio: holding.portfolio, name: "wege3")

      expect(repeated).not_to be_valid
      expect(repeated.errors[:name]).to eq(["já está na carteira, nesta classe."])
    end

    it "is accepted in another class" do
      expect(build(:holding, :international, portfolio: holding.portfolio, name: "WEGE3")).to be_valid
    end

    it "is accepted for fixed income held at another institution" do
      bond = create(:holding, :fixed_income, name: "CDB 110%", institution: "Banco A")

      expect(build(:holding, :fixed_income, portfolio: bond.portfolio, name: "CDB 110%", institution: "Banco B")).to be_valid
      expect(build(:holding, :fixed_income, portfolio: bond.portfolio, name: "cdb 110%", institution: "Banco A")).not_to be_valid
    end
  end

  it "counts a quantity or an amount left blank as zero, and keeps an unknown price unknown" do
    holding = create(:holding, quantity: "", amount: "", price: "")

    expect(holding.reload).to have_attributes(quantity: 0, amount: 0, price: nil)
  end

  it "refuses what isn't a number and a price of zero" do
    holding = build(:holding, quantity: "dez", price: "0", amount: "1,234")

    expect(holding).not_to be_valid
    expect(holding.errors[:quantity]).to eq(["informe um número com até 8 casas decimais, ex.: 1.200,50."])
    expect(holding.errors[:amount]).to eq(["informe um número com até 2 casas decimais, ex.: 1.200,50."])
    expect(holding.errors[:price]).to eq(["informe um valor maior que zero ou deixe em branco."])
  end

  it "keeps every decimal of a quantity" do
    expect(create(:holding, quantity: "1.234.567,12345678").reload.quantity).to eq(BigDecimal("1234567.12345678"))
  end

  describe "#value" do
    it "multiplies the quantity by the price" do
      expect(build(:holding, quantity: "0,004", price: "500.000").value).to eq(2_000)
    end

    it "converts a price in dollars" do
      expect(build(:holding, :international, quantity: "5", price: "200").value).to eq(5_400)
    end

    it "is the amount typed for fixed income" do
      expect(build(:holding, :fixed_income, amount: "12.000,50").value).to eq(BigDecimal("12000.5"))
    end

    it "is unknown while the quantity typed isn't a number" do
      expect(build(:holding, quantity: "dez").value).to be_nil
    end
  end

  it "goes by the price typed by hand until it is cleared" do
    holding = create(:holding, quantity: "10", price: "40", manual_price: "50")

    expect(holding.value).to eq(500)
    holding.update!(manual_price: "")
    expect(holding.value).to eq(400)
  end

  it "forgets the price when the ticker changes" do
    holding = create(:holding, name: "WEGE3", price: "40", price_updated_at: Time.current, price_error: "unknown")

    holding.update!(name: " wege3", quantity: "7")
    expect(holding.reload.price).to eq(40)
    holding.update!(name: "WEGE4")
    expect(holding.reload).to have_attributes(price: nil, price_updated_at: nil, price_error: nil)
  end

  describe "the score" do
    it "adds a point for each yes and takes one for each no" do
      holding = create(:holding)
      expect(holding).to have_attributes(score: 0, scored?: false, unanswered: 11)

      first, second, third = holding.questions.map(&:id)
      holding.update!(replies: { first => "yes", second => "yes", third => "no" })
      expect(holding.reload).to have_attributes(score: 1, scored?: true, unanswered: 8)

      holding.update!(replies: { first.to_s => "no" })
      expect(holding.reload.score).to eq(-1)
    end

    it "is typed for crypto and fixed income" do
      expect(build(:holding, :fixed_income)).to have_attributes(score: 0, scored?: false)
      expect(build(:holding, :fixed_income, typed_score: 0)).to have_attributes(score: 0, scored?: true)
      expect(build(:holding, :fixed_income, typed_score: "9,5")).not_to be_valid
    end

    it "is the typed one instead of the answers, until it is cleared" do
      etf = create(:holding, :international)
      score_holding(etf, 3)

      etf.update!(typed_score: 8)
      expect(etf).to have_attributes(score: 8, scored?: true)
      etf.update!(typed_score: "")
      expect(etf).to have_attributes(score: 3, scored?: true)
    end

    it "doesn't take answers to another questionnaire" do
      holding = create(:holding)
      question = holding.portfolio.questions.last

      expect(holding.update(replies: { question.id => "yes" })).to be(false)
      expect(holding.update(replies: { 0 => "yes" })).to be(false)
    end

    it "goes with the holding" do
      holding = create(:holding)
      score_holding(holding, 11)

      expect { holding.reload.destroy! }.to change(Answer, :count).to(0)
    end
  end

  it "says why it can't receive a contribution, the first reason first" do
    holding = create(:holding, asset_class_key: "international_stocks", paused: true, quantity: 0, price: nil)
    reasons = [holding.blocked_by]

    holding.update!(paused: false)
    reasons << holding.blocked_by
    score_holding(holding, -1)
    reasons << holding.blocked_by
    score_holding(holding, 3)
    reasons << holding.blocked_by
    holding.price = 10
    holding.portfolio.dollar_rate = nil
    reasons << holding.blocked_by
    holding.portfolio.dollar_rate = 5
    reasons << holding.blocked_by << holding.blocked_by(accept_empty: true)

    expect(reasons).to eq([:paused, :not_scored, :low_score, :price, :dollar_rate, :empty, nil])
    expect(holding.tap { it.quantity = "dez" }.blocked_by).to eq(:empty)
  end

  describe "#missing_for_price" do
    it "asks for the price, then for the dollar" do
      portfolio = build(:portfolio, dollar_rate: nil)

      expect(build(:holding, :international, portfolio:, price: nil).missing_for_price).to eq(:price)
      expect(build(:holding, :international, portfolio:).missing_for_price).to eq(:dollar_rate)
      expect(build(:holding, :international, portfolio:).value).to be_nil
    end

    it "asks for nothing once the price in reais is known" do
      expect(build(:holding).missing_for_price).to be_nil
      expect(build(:holding, :fixed_income).missing_for_price).to be_nil
    end
  end
end
