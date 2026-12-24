# frozen_string_literal: true

module EverydayHelper
  CHIP = "inline-flex min-h-touch min-w-0 max-w-full cursor-pointer items-center gap-1.5 rounded-full border px-3 text-left text-base " \
         "font-semibold focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-focus"
  CHIP_VARIANTS = {
    chosen: "border-line-strong bg-surface text-ink hover:bg-surface-hover",
    empty: "border-dashed border-line-strong bg-surface text-primary hover:bg-primary-soft"
  }.freeze
  CHECKBOX = "size-5 shrink-0 cursor-pointer rounded-xs accent-primary focus-visible:outline-2 " \
             "focus-visible:outline-offset-2 focus-visible:outline-focus"
  CARD = "rounded-lg border border-line bg-surface shadow-xs"
  # What it is over reaches the edges of the row, which has to be `relative`.
  ROW_BUTTON = "inline-flex max-w-full cursor-pointer items-center gap-1 text-left font-semibold outline-none after:absolute " \
               "after:inset-0 focus-visible:after:outline-2 focus-visible:after:-outline-offset-2 focus-visible:after:outline-focus"

  def chip_classes(variant) = "#{CHIP} #{CHIP_VARIANTS.fetch(variant)}"

  def row_button_classes(category) = "#{ROW_BUTTON} #{"text-primary" unless category}"

  def checkbox_classes = CHECKBOX

  def card_classes = CARD

  # Cents as money, hidden with the rest of the values.
  def cents(amount, whole: nil)
    private_money(reais(amount), whole: (reais(whole) if whole))
  end

  # Most entries are expenses, so only what came in has a sign.
  def entry_amount(entry)
    return cents(entry.amount_cents.abs) unless entry.inflow?

    tag.span(safe_join([tag.span("+", class: "values-hidden:hidden"), cents(entry.amount_cents)]), class: "text-success-ink")
  end

  # When and where it was, with the final of the card that was used when the bank says it. Under the title of a `day`, the
  # date is only said if it was another.
  def entry_details(entry, day: nil)
    final = entry.card_last4 || entry.account.last4
    [
      (l(entry.occurred_on, format: :short_day) unless entry.occurred_on == day), entry.account.name, (t("accounts.last4", last4: final) if final),
      (t("entries.installment", number: entry.installment, total: entry.installments) if entry.installment),
      (t("entries.purchased_on", date: l(entry.purchased_on, format: :short_day)) if entry.installment && entry.purchased_on)
    ].compact.join(" · ")
  end

  def account_status(bill)
    status = t(bill.closed ? "accounts.closed_bill" : "accounts.open_bill")
    bill.due_on ? "#{status}, #{t("accounts.due_on", date: l(bill.due_on, format: :short_day))}" : status
  end

  # Why a category was proposed, to be read after its name.
  def proposal_reason(proposal, entry)
    case proposal.reason
    when :name, :card_name
      where = t("reviews.reasons.on_card") if proposal.reason == :card_name
      t(proposal.uses == proposal.of ? "every_time" : "most_times", scope: "reviews.reasons", count: proposal.uses, of: proposal.of, where:)
    when :card
      t("reviews.reasons.card", uses: proposal.uses, of: proposal.of, last4: entry.card_last4)
    when :none then nil
    else t(proposal.reason, scope: "reviews.reasons")
    end
  end

  def month_name(month) = l(month, format: :month).upcase_first

  def day_name(day)
    day.today? ? t("entries.today") : l(day, format: :weekday).upcase_first
  end

  # When the bank last updated, or what to do when it can't.
  def connection_status(connection)
    updated = connection.bank_updated_at ? t("bank_connections.updated_at", time: l(connection.bank_updated_at, format: :short)) : t("bank_connections.never")
    [(t(connection.problem, scope: "bank_connections.problems") if connection.problem), updated].compact.join(" ")
  end

  def due_status(due)
    date = l(due.date, format: :short_day)
    return t("payables.due", date:) unless due.late? || due.date.today?

    tag.span(due.late? ? t("payables.late", date:) : t("payables.today"), class: "font-semibold text-warning-ink")
  end

  def paid_status(due)
    return t("payables.said_paid", date: l(due.date, format: :short_day)) if due.settlement

    t("payables.found_paid", date: l(due.entry.occurred_on, format: :short_day), description: due.entry.description)
  end

  private

  def reais(amount) = BigDecimal(amount) / 100
end
