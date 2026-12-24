# frozen_string_literal: true

# When each bill is due, and whether it was paid: the owner said so, or the bank shows the payment.
class Payable::Calendar
  # How many days before it is due a bill asks for attention.
  NOTICE = 10

  # The payment is looked for in 28 days around the due date, so it never counts for two months.
  EARLY = 10
  LATE = 17

  # How far from the expected amount a payment to a known name may be.
  TOLERANCE = 0.5

  Due = Data.define(:payable, :date, :settlement, :entry) do
    def paid? = settlement.present? || entry.present?

    def late? = date < Date.current

    def pressing? = !paid? && date <= Date.current + NOTICE
  end

  def pressing = dues.select(&:pressing?).sort_by(&:date)

  # Each bill with what is due next and what was paid last.
  def rows
    dues.group_by(&:payable).transform_values { |all| [all.find { !it.paid? }, all.reverse.find(&:paid?)] }
  end

  private

  def dues
    @dues ||= Payable.includes(:settlements).order(:due_day, :description).flat_map { dues_of(it) }
  end

  # From the day it was added until far enough to always have a next one.
  def dues_of(payable)
    added_on = payable.created_at.to_date
    months = (0..((Date.current.year * 12) + Date.current.month - (added_on.year * 12) - added_on.month + 2))
    dates = months.map { payable.due_on(added_on.beginning_of_month + it.months) }.select { it >= added_on }
    dates.map do |date|
      settlement = payable.settlements.find { it.month == date.beginning_of_month }
      Due.new(payable, date, settlement, payment(payable, date))
    end
  end

  def payment(payable, date)
    entries.select { it.occurred_on.between?(date - EARLY, date + LATE) && pays?(it, payable) }.
      min_by { (it.occurred_on - date).abs }
  end

  # By the name with about the same amount or, when the owner didn't say the name, by the exact amount.
  def pays?(entry, payable)
    difference = (entry.amount_cents.abs - payable.amount_cents).abs
    return true if difference.zero? && payable.bank_text.nil?

    name = Entry.name_key(payable.bank_text || payable.description)
    entry.name_key.include?(name) && difference <= payable.amount_cents * TOLERANCE
  end

  def entries
    @entries ||= Entry.outflow.present_in_bank.where(occurred_on: (Payable.minimum(:created_at).to_date - EARLY)..).to_a
  end
end
