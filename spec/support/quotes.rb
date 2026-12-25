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

  # Answers with the earnings and the book value of each symbol, and before that with the cookie and the code it asks for.
  def stub_fundamentals(companies = {})
    result = companies.map do |symbol, (earnings, book_value, currency)|
      { symbol:, epsTrailingTwelveMonths: earnings, bookValue: book_value, currency: "BRL", financialCurrency: currency || "BRL" }
    end
    stub_request(:get, "https://#{Quotes::Fundamentals::COOKIE_HOST}/").
      to_return(status: 404, headers: { "Set-Cookie" => "A3=cookie; Path=/; Secure" })
    stub_request(:get, "https://#{Quotes::HOST}/v1/test/getcrumb").with(headers: { "Cookie" => "A3=cookie" }).to_return(body: "cr/umb")
    stub_request(:get, "https://#{Quotes::HOST}/v7/finance/quote").
      with(query: hash_including("crumb" => "cr/umb"), headers: { "Cookie" => "A3=cookie" }).
      to_return(body: { quoteResponse: { result: } }.to_json)
  end

  def stub_quotes_unavailable
    stub_request(:get, "https://#{Quotes::HOST}/v8/finance/spark").with(query: hash_including({})).to_timeout
  end
end

RSpec.configure do |config|
  config.include QuoteHelpers
  config.before do
    stub_quotes
    stub_fundamentals
  end
end
