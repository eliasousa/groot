# frozen_string_literal: true

module ContributionsHelper
  # Why a class below its goal got nothing.
  def notice_text(notice, contribution)
    scope = "contributions.notices"
    asset_class = notice.asset_class.name
    return t(notice.reason, scope:, asset_class:) if notice.reason == :unit_too_expensive
    return t(:no_holdings, scope:, asset_class:) if notice.holdings.empty?

    reasons = notice.holdings.group_by { contribution.blocked_by(it) }.map do |reason, holdings|
      "#{t(reason, scope: "blocked_by").upcase_first}: #{holdings.map(&:name).to_sentence}."
    end
    [t(:nobody, scope:, asset_class:), *reasons].join(" ")
  end

  # The same question with other holdings left out. It goes back to the suggestion, not to the top of the page.
  def leaving_out_path(contribution, holdings)
    question = { amount: number(contribution.amount, decimals: 2), left_out_ids: holdings.map(&:id) }
    question[:accept_empty] = 1 if contribution.accept_empty
    new_contribution_path(contribution: question, anchor: "suggestion")
  end

  def purchase_quantity(purchase)
    purchase.quantity ? number(purchase.quantity) : "–"
  end
end
