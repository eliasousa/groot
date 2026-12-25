# frozen_string_literal: true

# Brings the dollar and the prices up to date. What can't be updated keeps the price it had, with the reason:
# "unknown" when only that ticker wasn't found, "unavailable" when nothing could be fetched. What the companies earn and
# own comes along once a day, and does without a warning when it can't: the prices don't depend on it.
class Portfolio::PriceUpdate
  DOLLAR = "BRL=X"

  attr_reader :portfolio

  def initialize(portfolio)
    @portfolio = portfolio
    @holdings = portfolio.holdings.reject(&:fixed_income?)
  end

  # Whether the prices could be fetched.
  def run
    fetch_quotes
    fetch_fundamentals
    @now = Time.current

    portfolio.transaction do
      portfolio.prices_checked_at = @now
      update(portfolio, :dollar_rate, @quotes[DOLLAR])
      @holdings.each { update(it, :price, price_of(it)) }
      @fundamentals.each { |holding, values| holding.update!(**values, fundamentals_updated_at: @now) }
    end
    @error == "unknown"
  end

  private

  def fetch_quotes
    @quotes = Quotes.fetch([DOLLAR, *@holdings.map(&:symbol)])
    @error = "unknown"
  rescue Quotes::Unavailable => error
    Rails.logger.warn("Prices not updated: #{error.message}")
    @quotes = {}
    @error = "unavailable"
  end

  # When the prices can't be fetched, neither can these.
  def fetch_fundamentals
    stale = @error == "unknown" ? @holdings.select(&:fundamentals_stale?) : []
    found = stale.any? ? Quotes::Fundamentals.fetch(stale.map(&:symbol)) : {}
    @fundamentals = stale.index_with { found.fetch(it.symbol, { earnings_per_share: nil, book_value_per_share: nil }) }
  rescue Quotes::Unavailable => error
    Rails.logger.warn("Fundamentals not updated: #{error.message}")
    @fundamentals = {}
  end

  # Crypto is quoted in dollars, but its price is kept in reais.
  def price_of(holding)
    quote = @quotes[holding.symbol]
    quote *= portfolio.dollar_rate || 0 if quote && !holding.in_dollars? && holding.asset_class.quoted_in_dollars?
    quote&.round(quote < 1 ? 8 : 2)
  end

  def update(record, attribute, value)
    if value&.positive?
      record.update!(attribute => value, "#{attribute}_updated_at": @now, "#{attribute}_error": nil)
    else
      record.update!("#{attribute}_error": @error)
    end
  end
end
