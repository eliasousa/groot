# frozen_string_literal: true

# What companies earned in the last twelve months and what they own, by share. Unlike the prices, the source only gives
# them to who has a cookie and the code that goes with it, so both are asked for first.
module Quotes::Fundamentals
  COOKIE_HOST = "fc.yahoo.com"
  FIELDS = %w[epsTrailingTwelveMonths bookValue currency financialCurrency].join(",")

  # By symbol. One it doesn't know, or that has its accounts in another currency, is left out.
  def self.fetch(symbols)
    cookie = fetch_cookie
    crumb = fetch_crumb(cookie)
    symbols.uniq.each_slice(Quotes::BATCH).map { fetch_batch(it, crumb, cookie) }.reduce({}, :merge)
  end

  # The page itself doesn't exist, but the answer brings the cookie.
  def self.fetch_cookie
    cookie = Quotes.get("/", host: COOKIE_HOST)["Set-Cookie"]
    raise Quotes::Unavailable, "no cookie" unless cookie

    cookie.split(";").first
  end

  def self.fetch_crumb(cookie)
    response = Quotes.get("/v1/test/getcrumb", "Cookie" => cookie)
    raise Quotes::Unavailable, response.code unless response.is_a?(Net::HTTPSuccess)

    response.body
  end

  def self.fetch_batch(symbols, crumb, cookie)
    query = { symbols: symbols.join(","), fields: FIELDS, crumb: }.to_query
    companies = Quotes.read(Quotes.get("/v7/finance/quote?#{query}", "Cookie" => cookie)).dig("quoteResponse", "result").to_a

    companies.select { it["currency"] == it["financialCurrency"] }.to_h do |company|
      [company["symbol"], { earnings_per_share: company["epsTrailingTwelveMonths"], book_value_per_share: company["bookValue"] }]
    end
  end
  private_class_method :fetch_cookie, :fetch_crumb, :fetch_batch
end
