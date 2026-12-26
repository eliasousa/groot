# frozen_string_literal: true

# What part of the salary goes to each category, from a month on. A change starts a new one, so past months keep theirs.
class BudgetPlan < ApplicationRecord
  DEFAULT = {
    "Liberdade Financeira" => 30, "Metas" => 24, "Custos Fixos" => 20, "Conforto" => 20, "Prazeres" => 5, "Conhecimento" => 1
  }.freeze
  FROM_THE_START = Date.new(2000)

  has_many :shares, class_name: "BudgetShare", dependent: :destroy, inverse_of: :budget_plan, autosave: true

  validate :shares_add_up

  def self.start
    create!(starts_on: FROM_THE_START).tap do |plan|
      DEFAULT.each { |name, percent| plan.shares.create!(category: Category.principal_named(name, "expense"), percent:) }
    end
  end

  def self.of(month) = where(starts_on: ..month).order(:starts_on).last

  def self.current = of(Date.current)

  # The current plan with these percentages, by category id, from this month on. It isn't saved.
  def self.changed(percents)
    month = Date.current.beginning_of_month
    plan = includes(:shares).find_by(starts_on: month) || new(starts_on: month)
    plan.shares.each { it.percent = 0 }
    percents.each do |category_id, percent|
      share = plan.shares.find { it.category_id == category_id } || plan.shares.build(category_id:)
      share.percent = percent.presence || 0
    end
    plan
  end

  def percent_of(category)
    shares.find { it.category_id == category.id }&.percent.to_i
  end

  def total = shares.sum { it.percent.to_i }

  # The salary in cents for each category id. What the rounding leaves goes to the highest percentage.
  def split(salary_cents)
    used = shares.select { it.percent.positive? }.sort_by { [-it.percent, it.id] }
    amounts = used.to_h { [it.category_id, salary_cents * it.percent / 100] }
    amounts[used.first.category_id] += salary_cents - amounts.values.sum
    amounts
  end

  private

  # A plan is made empty the first time, and then has its shares.
  def shares_add_up
    errors.add(:base, :total, total:) if shares.any? && total != 100
  end
end
