# frozen_string_literal: true

# A bill of every month ("conta a pagar"), which is only a reminder. What counts as spent is the payment the bank brings.
class Payable < ApplicationRecord
  has_many :settlements, class_name: "PayableSettlement", dependent: :destroy, inverse_of: :payable

  attribute :amount, LocalizedDecimal.new(precision: 15, scale: 2)

  normalizes :description, :bank_text, with: -> { it.squish.presence }
  validates :description, presence: true
  validates :amount, presence: true, if: -> { amount_before_type_cast.blank? }
  validates :amount, written_number: { positive: true }
  validates :due_day, inclusion: { in: 1..31 }

  after_find { self.amount = BigDecimal(amount_cents) / 100 }
  before_save { self.amount_cents = (amount * 100).to_i }
  before_update :keep_what_was_paid

  # In a month without that day, it is due on the last one.
  def due_on(month) = month.beginning_of_month + ([due_day, month.end_of_month.day].min - 1)

  private

  # A month found paid stays so when the bill changes. With another name, the payment of this one is looked for again.
  def keep_what_was_paid
    months = Calendar.new.months_found(self)
    months = months.select { it < Date.current.beginning_of_month } if bank_text_changed?
    months.each { settlements.create!(month: it) }
  end
end
