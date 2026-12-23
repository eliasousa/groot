# frozen_string_literal: true

module PortfoliosHelper
  def price(holding)
    "#{holding.in_dollars? ? "US$" : "R$"}\u00A0#{number(holding.current_price, decimals: 2)}"
  end

  # When the prices are from, and whether the last attempt to update them failed.
  def prices_status(portfolio)
    updated_at = portfolio.dollar_rate_updated_at
    return t("portfolios.summary.never_updated") unless updated_at

    t(portfolio.dollar_rate_error ? "not_updated" : "updated", scope: "portfolios.summary", time: l(updated_at, format: :short))
  end

  # A ticker that wasn't found, while no price typed by hand stands in for it.
  def price_warning(holding)
    return if holding.price_error != "unknown" || holding.manual_price

    updated_at = holding.price_updated_at
    [t("portfolios.holding.unknown"), (t("portfolios.holding.price_from", time: l(updated_at, format: :short)) if updated_at)].compact.join(" ")
  end

  # A holding in one line of text, with what an import is changing in it.
  def import_line(holding)
    [holding.name, holding.institution.presence, import_worth(holding), import_was(holding)].compact.join(" · ")
  end

  private

  def import_worth(holding)
    return money(holding.value) if holding.fixed_income?

    quantity = number(holding.quantity)
    return "#{quantity} · #{t(holding.missing_for_price, scope: "portfolios.holding.missing")}" unless holding.value

    "#{quantity} × #{price(holding)} = #{money(holding.value)}"
  end

  def import_was(holding)
    return if holding.new_record? || !holding.changed?

    values = holding.changes.map do |name, (before, _)|
      "#{Holding.human_attribute_name(name).downcase} #{before ? number(before) : "–"}"
    end
    t("portfolios.import.was", values: values.join(", "))
  end
end
