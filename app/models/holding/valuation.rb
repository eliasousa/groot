# frozen_string_literal: true

# Whether the price of a stock is low or high beside its fair price: the one typed by hand or, without it, the one Graham's
# formula gives. It only informs, and changes neither the score nor what is suggested.
class Holding::Valuation
  # Graham wouldn't pay more than 15 times the earnings and 1.5 times the book value.
  MULTIPLE = BigDecimal("22.5")
  # Up to this far from the fair price, in %, the price is still fair.
  MARGIN = 10

  attr_reader :holding

  delegate :earnings_per_share, :book_value_per_share, :fundamentals_updated_at, to: :holding

  def initialize(holding)
    @holding = holding
  end

  def fair_price
    holding.manual_fair_price || graham
  end

  def typed? = holding.manual_fair_price.present?

  # How far the price is from the fair one, in %: negative when it is below.
  def gap
    (holding.current_price / fair_price - 1) * 100
  end

  # :cheap, :fair or :expensive, :none when the formula has no answer for the company, or nil while something is unknown.
  def verdict
    if fair_price
      return unless holding.current_price

      gap.abs <= MARGIN ? :fair : (gap.negative? ? :cheap : :expensive)
    elsif known?
      :none
    end
  end

  private

  def known? = earnings_per_share.present? && book_value_per_share.present?

  # There is no fair price for who loses money or owes more than it owns.
  def graham
    return unless known? && earnings_per_share.positive? && book_value_per_share.positive?

    (MULTIPLE * earnings_per_share * book_value_per_share).sqrt(16).round(2)
  end
end
