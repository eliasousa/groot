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

  STANDING_CLASSES = {
    buy: "border-success-line bg-success-soft text-success-ink",
    wait: "border-neutral-line bg-neutral-soft text-neutral-ink"
  }.freeze

  def score_text(holding)
    return t("portfolios.holding.not_scored") unless holding.scored?

    score = t("portfolios.holding.score", score: holding.score)
    return score if !holding.scored_by_answers? || holding.unanswered.zero?

    "#{score} · #{t("portfolios.holding.unanswered", count: holding.unanswered)}"
  end

  # Whether to buy, to wait or why it is out. The missing score is already said beside it.
  def standing_tag(portfolio, holding)
    case standing = portfolio.standing_of(holding)
    when :buy, :wait
      tag.p t(standing, scope: "portfolios.holding"),
            class: "inline-flex rounded-full border px-2 py-0.5 text-xs font-semibold #{STANDING_CLASSES.fetch(standing)}"
    when :out
      reason = holding.blocked_by
      tag.p t("portfolios.holding.out", reason: t(reason, scope: "blocked_by")), class: "text-sm text-ink-muted" unless reason == :not_scored
    end
  end

  VERDICT_CLASSES = {
    cheap: "border-success-line bg-success-soft text-success-ink",
    fair: "border-neutral-line bg-neutral-soft text-neutral-ink",
    expensive: "border-warning-line bg-warning-soft text-warning-ink"
  }.freeze

  # Whether a stock is cheap, fair or expensive, or nothing when there is no fair price to tell.
  def verdict_tag(valuation)
    verdict = valuation&.verdict
    return unless VERDICT_CLASSES.key?(verdict)

    tag.span t(verdict, scope: "holdings.valuation"),
             class: "inline-flex rounded-full border px-2 py-0.5 text-xs font-semibold #{VERDICT_CLASSES.fetch(verdict)}"
  end

  def gap_text(valuation)
    return t("holdings.valuation.none") if valuation.verdict == :none

    t(valuation.gap.negative? ? "below" : "above", scope: "holdings.valuation",
                                                   percentage: percentage(valuation.gap.abs), price: money(valuation.fair_price))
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
