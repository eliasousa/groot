# frozen_string_literal: true

# A card's bill that already closed.
class Bill < ApplicationRecord
  # The payment is looked for in 28 days around the due date, from when a bill usually closes, so it never counts for two.
  EARLY = 15
  LATE = 12

  belongs_to :account

  # The bank doesn't say it, but shows the payment: in the card, maybe in parts, or only leaving another account, and then
  # it has to be the exact amount.
  def paid?
    near = Entry.present_in_bank.where(occurred_on: (due_on - EARLY)..(due_on + LATE))
    account.entries.inflow.merge(near).select(&:bill_payment?).sum(&:amount_cents) >= total_cents ||
      near.where(amount_cents: -total_cents).where.not(account_id:).any?(&:bill_payment?)
  end
end
