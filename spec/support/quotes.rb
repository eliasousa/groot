# frozen_string_literal: true

require "webmock/rspec"

WebMock.disable_net_connect!(allow_localhost: true)

module QuoteHelpers
  # Answers with the price of each symbol, as Yahoo Finance does. With none, it answers that it knows no symbol.
  def stub_quotes(prices = {})
    body = prices.transform_values { { close: [1, it, nil] } }.to_json
    stub_request(:get, "https://#{Quotes::HOST}/v8/finance/spark").with(query: hash_including({})).
      to_return(status: prices.empty? ? 404 : 200, body:)
  end

  def stub_quotes_unavailable
    stub_request(:get, "https://#{Quotes::HOST}/v8/finance/spark").with(query: hash_including({})).to_timeout
  end
end

RSpec.configure do |config|
  config.include QuoteHelpers
  config.before { stub_quotes }
end
