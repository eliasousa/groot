# frozen_string_literal: true

require "rails_helper"

RSpec.describe Quotes::Fundamentals do
  it "gives what each company earns and owns, by share" do
    stub_fundamentals("ITUB4.SA" => [4.23, 20.801], "MGLU3.SA" => [-0.01, 14.402], "NOVA3.SA" => [nil, nil])

    expect(described_class.fetch(["ITUB4.SA", "MGLU3.SA", "NOVA3.SA", "GONE3.SA"])).to eq(
      "ITUB4.SA" => { earnings_per_share: BigDecimal("4.23"), book_value_per_share: BigDecimal("20.801") },
      "MGLU3.SA" => { earnings_per_share: BigDecimal("-0.01"), book_value_per_share: BigDecimal("14.402") },
      "NOVA3.SA" => { earnings_per_share: nil, book_value_per_share: nil }
    )
  end

  it "leaves out a company with its accounts in another currency than its price" do
    stub_fundamentals("FORA3.SA" => [1.5, 10, "USD"])

    expect(described_class.fetch(["FORA3.SA"])).to eq({})
  end

  it "tells when the source gives no cookie, no code or no answer" do
    [
      ["https://#{described_class::COOKIE_HOST}/", { status: 404 }],
      [%r{getcrumb}, { status: 429 }],
      [%r{v7/finance/quote}, { status: 401 }],
      [%r{v7/finance/quote}, { body: "<html>" }]
    ].each do |address, answer|
      stub_fundamentals
      stub_request(:get, address).to_return(answer)

      expect { described_class.fetch(["ACAO3.SA"]) }.to raise_error(Quotes::Unavailable)
    end
  end
end
