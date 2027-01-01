# frozen_string_literal: true

module ReconciliationsHelper
  # When it was and which installment, all there is to say of what is of a single account.
  def entry_line(entry, name: true)
    [
      (entry.description if name), l(entry.occurred_on, format: :short_day),
      (t("entries.installment", number: entry.installment, total: entry.installments) if entry.installment),
      (t("entries.purchased_on", date: l(entry.purchased_on, format: :short_day)) if entry.purchased_on)
    ].compact.join(" · ")
  end

  # What to know before removing what the file doesn't have.
  def extra_notes(reconciliation, entry)
    notes = {
      another_bill: reconciliation.in_another_bill?(entry), not_typed: !entry.manual?, ends: entry.manual? && entry.repeats?
    }
    notes.select { |_, applies| applies }.keys.map { t(it, scope: "reconciliations.show") }
  end
end
