# frozen_string_literal: true

module ContributionsHelper
  # Why a class below its goal got nothing.
  def notice_text(notice)
    scope = "contributions.notices"
    asset_class = notice.asset_class.name
    return t(notice.reason, scope:, asset_class:) if notice.reason == :unit_too_expensive
    return t(:no_holdings, scope:, asset_class:) if notice.holdings.empty?

    reasons = notice.holdings.group_by(&:blocked_by).map do |reason, holdings|
      "#{t(reason, scope: "blocked_by").upcase_first}: #{holdings.map(&:name).to_sentence}."
    end
    [t(:nobody, scope:, asset_class:), *reasons].join(" ")
  end

  def purchase_quantity(purchase)
    purchase.quantity ? number(purchase.quantity) : "–"
  end
end
