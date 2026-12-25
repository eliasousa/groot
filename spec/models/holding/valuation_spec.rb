# frozen_string_literal: true

require "rails_helper"

RSpec.describe Holding::Valuation do
  def valuation(**attributes)
    build(:holding, earnings_per_share: 4, book_value_per_share: 10, **attributes).valuation
  end

  it "takes the fair price from Graham's formula" do
    # The square root of 22.5 × 4 × 10.
    expect(valuation(price: "40")).to have_attributes(fair_price: 30, typed?: false, verdict: :expensive)
    expect(valuation(price: "40").gap.round(1)).to eq(BigDecimal("33.3"))
  end

  it "prefers the one typed by hand" do
    expect(valuation(price: "40", manual_fair_price: "50")).to have_attributes(fair_price: 50, typed?: true, gap: -20, verdict: :cheap)
  end

  it "is fair up to 10% away" do
    verdicts = %w[26,99 27 30 33 33,01].map { valuation(price: it).verdict }

    expect(verdicts).to eq(%i[cheap fair fair fair expensive])
  end

  it "compares with the price typed by hand when there is one" do
    expect(valuation(price: "40", manual_price: "20").verdict).to eq(:cheap)
  end

  it "has no fair price for who loses money or owes more than it owns" do
    expect(valuation(earnings_per_share: -1)).to have_attributes(fair_price: nil, verdict: :none)
    expect(valuation(book_value_per_share: -1)).to have_attributes(fair_price: nil, verdict: :none)
  end

  it "says nothing while something is unknown" do
    expect(valuation(earnings_per_share: nil).verdict).to be_nil
    expect(valuation(book_value_per_share: nil).verdict).to be_nil
    expect(valuation(price: nil).verdict).to be_nil
  end

  it "is only for Brazilian stocks" do
    classes = AssetClass.all.select { build(:holding, asset_class_key: it.key).valuation }

    expect(classes.map(&:key)).to eq(["national_stocks"])
  end
end
