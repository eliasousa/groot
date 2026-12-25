# frozen_string_literal: true

require "net/http"

# What things are trading at now, from Yahoo Finance: free, with no key, and for stocks, funds, crypto and the dollar
# alike. It isn't an official service, so it may change or stop answering at any time.
module Quotes
  HOST = "query1.finance.yahoo.com"
  # The most symbols it takes at once.
  BATCH = 20
  FAILURES = [SocketError, SystemCallError, IOError, Timeout::Error, OpenSSL::SSL::SSLError].freeze

  class Unavailable < StandardError; end

  # The price of each symbol. One it doesn't know is left out.
  def self.fetch(symbols)
    symbols.uniq.each_slice(BATCH).map { fetch_batch(it) }.reduce({}, :merge)
  end

  def self.fetch_batch(symbols)
    # Five days, because the last price of a holiday or of a fund that barely trades is from an earlier one.
    query = { symbols: symbols.join(","), range: "5d", interval: "1d" }.to_query
    response = get("/v8/finance/spark?#{query}")
    return {} if response.is_a?(Net::HTTPNotFound)

    read(response).transform_values { it["close"].to_a.compact.last }.compact
  end
  private_class_method :fetch_batch

  def self.get(path, host: HOST, **headers)
    Net::HTTP.start(host, use_ssl: true, open_timeout: 5, read_timeout: 10) do |http|
      # It refuses the default one of Ruby.
      http.get(path, "User-Agent" => "Mozilla/5.0", **headers)
    end
  rescue *FAILURES => error
    raise Unavailable, error.message
  end

  def self.read(response)
    raise Unavailable, response.code unless response.is_a?(Net::HTTPSuccess)

    JSON.parse(response.body, decimal_class: BigDecimal)
  rescue JSON::ParserError => error
    raise Unavailable, error.message
  end
end
