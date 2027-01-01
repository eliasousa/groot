# frozen_string_literal: true

# A bank account or a card. The ones with no connection were added by the owner, came from Organizze, or lost theirs.
class Account < ApplicationRecord
  # With fewer entries in common than this, two accounts may only look alike.
  ALIKE = 3

  belongs_to :bank_connection, optional: true
  has_many :entries, dependent: :destroy, inverse_of: :account
  has_many :bills, dependent: :destroy, inverse_of: :account

  enum :kind, { checking: "checking", card: "card" }, validate: true

  normalizes :name, with: -> { it.squish }
  validates :name, presence: true

  scope :in_order, -> { order(kind: :desc).order(Arel.sql("name COLLATE NOCASE")) }

  # The others keep what they had, but nothing says how much is in them today.
  scope :connected, -> { where.not(bank_connection_id: nil) }

  scope :unconnected, -> { where(bank_connection_id: nil) }

  # The account that already has the most of these entries, if it has enough of them.
  def self.most_alike(rows)
    return if rows.empty?

    counts = includes(:entries).index_with { Entry::Matcher.new(it.entries.to_a, rows).matches(loose: false).size }
    account, count = counts.max_by(&:last)
    account if count.to_i >= [ALIKE, rows.size].min
  end

  def label
    [name, (I18n.t("accounts.last4", last4:) if last4)].compact.join(" · ")
  end

  # What is to be paid next: the bill that closed and isn't due yet or, if there is none or it was paid, what the open one
  # has so far. `paid` is the last one that closed, if it was paid.
  def current_bill
    return unless card?

    closed = bills.select { it.due_on >= Date.current }.min_by(&:due_on)
    last = closed || bills.max_by(&:due_on)
    paid = last if last&.paid?
    return CurrentBill.new(closed.due_on, closed.total_cents, true, nil) if closed && !paid

    CurrentBill.new(next_due_on, open_bill_cents, false, paid)
  end

  CurrentBill = Data.define(:due_on, :total_cents, :closed, :paid)

  private

  # The bank may still say when the one that closed is due.
  def next_due_on
    last = bills.map(&:due_on).max
    return due_on if due_on && due_on >= Date.current && (last.nil? || due_on > last)
    return unless last

    last = last.next_month
    last = last.next_month while last < Date.current
    last
  end

  # Unknown when the bank doesn't say which bill each purchase goes to. Some banks call a bill by the month it is due and
  # others by the one it closes, so the open one is what comes after the last that closed, by the name the bank gave it.
  # The payment of the one before comes among its purchases.
  def open_bill_cents
    open = entries.present_in_bank.where(bill_id: nil).where.not(bill_month: nil)
    if bills.any?
      last_closed = entries.joins(:bill).maximum(:bill_month) or return
      open = open.where(bill_month: last_closed.next_month..)
    end
    month = open.minimum(:bill_month) or return

    -open.where(bill_month: month).reject { it.inflow? && it.bill_payment? }.sum(&:amount_cents)
  end
end
