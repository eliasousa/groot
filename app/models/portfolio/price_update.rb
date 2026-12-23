# frozen_string_literal: true

# Brings the dollar and the prices up to date. What can't be updated keeps the price it had, with the reason:
# "unknown" when only that ticker wasn't found, "unavailable" when nothing could be fetched.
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
    @now = Time.current

    portfolio.transaction do
      portfolio.prices_checked_at = @now
      update(portfolio, :dollar_rate, @quotes[DOLLAR])
      @holdings.each { update(it, :price, price_of(it)) }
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
