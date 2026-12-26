# frozen_string_literal: true

require "rails_helper"

RSpec.describe Quotes do
  it "gives the last price of each symbol, and leaves out the ones without one" do
    stub_request(:get, "https://#{Quotes::HOST}/v8/finance/spark").
      with(query: { symbols: "PETR3.SA,GONE,BRL=X", range: "5d", interval: "1d" }).
      to_return(body: '{"PETR3.SA":{"close":[45.1,46.12,null]},"GONE":{"close":null},"BRL=X":{"close":[5.6479]}}')

    expect(described_class.fetch(["PETR3.SA", "GONE", "BRL=X", "PETR3.SA"])).to eq(
      "PETR3.SA" => BigDecimal("46.12"), "BRL=X" => BigDecimal("5.6479")
    )
  end

  it "asks for as many at once as the source takes" do
    request = stub_quotes("T1" => 10)

    expect(described_class.fetch((1..45).map { "T#{it}" })).to eq("T1" => 10)
    expect(request).to have_been_requested.times(3)
  end

  it "knows none when the source finds none" do
    expect(described_class.fetch(["GONE"])).to eq({})
  end

  it "tells when the source doesn't answer, refuses or answers something else" do
    [{ status: 429 }, { status: 500 }, { body: "<html>" }].each do |answer|
      stub_request(:get, /#{Quotes::HOST}/).to_return(answer)
      expect { described_class.fetch(["DIA"]) }.to raise_error(Quotes::Unavailable)
    end

    [Timeout::Error, Net::HTTPBadResponse].each do |failure|
      stub_request(:get, /#{Quotes::HOST}/).to_raise(failure)
      expect { described_class.fetch(["DIA"]) }.to raise_error(Quotes::Unavailable)
    end
  end
end
