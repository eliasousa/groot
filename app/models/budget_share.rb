# frozen_string_literal: true

class BudgetShare < ApplicationRecord
  belongs_to :budget_plan
  belongs_to :category

  validates :percent, numericality: { only_integer: true, in: 0..100 }
end
