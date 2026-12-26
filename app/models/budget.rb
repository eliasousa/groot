# frozen_string_literal: true

# One month: what each category may spend, from the salary, and what it spent, from what was confirmed.
class Budget
  Line = Data.define(:category, :percent, :planned_cents, :adjusted, :spent_cents) do
    def available_cents = planned_cents - spent_cents

    def over? = available_cents.negative?
  end

  # How much of an amount was used, from 0 to 100. Anything spent where nothing was planned is all of it.
  def self.used_percent(spent_cents, planned_cents)
    return spent_cents.positive? ? 100 : 0 unless planned_cents.positive?

    (spent_cents * 100.0 / planned_cents).clamp(0, 100).round
  end

  attr_reader :month

  def initialize(month)
    @month = month.beginning_of_month
  end

  # The salary of the month or, while it isn't in, the last one there was.
  def salary_cents = provisional? ? last_salary_cents : own_salary_cents

  def provisional? = own_salary_cents.zero?

  # When the salary in use is from, if there is one.
  def salary_month
    provisional? ? last_salary_month : month
  end

  def income_cents
    @income_cents ||= confirmed.joins(:category).where(categories: { kind: "income" }).sum(:amount_cents)
  end

  # The categories that have a part of the salary or an amount of their own this month, the largest first.
  def lines
    @lines ||= principals.filter_map do |category|
      percent = plan.percent_of(category)
      adjustment = adjustments[category.id]
      next if percent.zero? && adjustment.nil?

      planned = adjustment&.amount_cents || split.fetch(category.id)
      Line.new(category:, percent:, planned_cents: planned, adjusted: adjustment.present?, spent_cents: spent(category))
    end.sort_by.with_index { |line, index| [-line.percent, index] }
  end

  def planned_cents = lines.sum(&:planned_cents)

  def available_cents = planned_cents - spent_cents

  def over? = available_cents.negative?

  # How much of the month has gone by, while it is the current one.
  def elapsed_percent
    Date.current.day * 100 / month.end_of_month.day if month == Date.current.beginning_of_month
  end

  def spent_cents = lines.sum(&:spent_cents) + others.sum(&:last)

  # What was spent in categories with no part of the salary.
  def others
    @others ||= (principals - lines.map(&:category)).map { [it, spent(it)] }.reject { |_, spent| spent.zero? }
  end

  # What was not reviewed yet, and so is missing from the numbers.
  def pending
    @pending ||= Entry.unconfirmed.present_in_bank.in_month(month)
  end

  # What the percentages give a category, before any adjustment.
  def share_cents(category) = split.fetch(category.id, 0)

  # The amounts of this month alone, by category id. A blank goes back to the percentage. Nothing is saved if one is wrong.
  def adjust(amounts)
    records = amounts.map do |category_id, amount|
      adjustments[category_id] ||= BudgetAdjustment.new(category_id:, month:)
      adjustments[category_id].tap { it.amount = amount }
    end
    blank, typed = records.partition { it.amount_before_type_cast.blank? }
    return false unless typed.map(&:valid?).all?

    BudgetAdjustment.transaction do
      blank.each(&:destroy!)
      typed.each(&:save!)
    end
    @lines = @adjustments = @others = nil
    true
  end

  def adjustments
    @adjustments ||= BudgetAdjustment.where(month:).index_by(&:category_id)
  end

  private

  def plan = @plan ||= BudgetPlan.includes(:shares).of(month)

  def split = @split ||= plan.split(salary_cents)

  # What the bank took back wasn't spent.
  def confirmed = Entry.confirmed.present_in_bank.in_month(month)

  def own_salary_cents
    @own_salary_cents ||= [salaries.in_month(month).sum(:amount_cents), 0].max
  end

  def salaries = Entry.confirmed.present_in_bank.where(category_id: Category.salary.family_ids)

  def last_salary_month
    @last_salary_month ||= salaries.inflow.where(counted_on: ...month).maximum(:counted_on)&.beginning_of_month
  end

  def last_salary_cents
    last_salary_month ? salaries.in_month(last_salary_month).sum(:amount_cents) : 0
  end

  # Archived ones too: what was spent in them doesn't go away.
  def principals
    @principals ||= Category.expense.principal.includes(:children).by_name.to_a
  end

  # Refunds come in, and so take from what was spent.
  def spent(category)
    @sums ||= confirmed.group(:category_id).sum(:amount_cents)
    -category.family_ids.sum { @sums.fetch(it, 0) }
  end
end
