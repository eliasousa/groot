# frozen_string_literal: true

# The amount a category has in one month, in place of its part of the salary.
class BudgetAdjustment < ApplicationRecord
  belongs_to :category

  attribute :amount, LocalizedDecimal.new(precision: 15, scale: 2)

  validates :amount, written_number: true
  validates :amount_cents, presence: true

  after_find { self.amount = BigDecimal(amount_cents) / 100 }
  before_validation { self.amount_cents = (amount * 100).to_i if amount }
end
