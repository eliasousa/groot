# frozen_string_literal: true

require "rails_helper"

RSpec.describe Budget do
  let(:month) { Date.new(2026, 12, 1) }
  let(:budget) { described_class.new(month) }

  before do
    travel_to Time.zone.local(2026, 12, 20, 12)
    Category.start
  end

  def confirm(cents, category, on: month + 9, **)
    create(:entry, :confirmed, amount_cents: cents, category:, occurred_on: on, **)
  end

  def named(name) = Category.find_by!(name:)

  def planned(budget) = budget.lines.to_h { [it.category.name, it.planned_cents] }

  def line(name) = budget.lines.find { it.category.name == name }

  describe "a worked example" do
    let(:example) do
      {
        "Liberdade Financeira" => 3_703_72, "Metas" => 2_962_96, "Custos Fixos" => 2_469_13, "Conforto" => 2_469_13,
        "Prazeres" => 617_28, "Conhecimento" => 123_45
      }
    end

    before { confirm(12_345_67, Category.salary) }

    it "divides the salary to the last cent" do
      expect(planned(budget)).to eq(example)
      expect(budget.planned_cents).to eq(12_345_67)
    end

    it "counts purchases and refunds, but neither bill payments nor transfers" do
      market = create(:category, name: "Mercado", parent: named("Custos Fixos"))
      confirm(-500_00, market)
      confirm(80_00, market)
      confirm(-500_00, Category.bill_payment)
      confirm(-1_000_00, Category.transfer)
      confirm(1_000_00, Category.transfer)

      expect(line("Custos Fixos")).to have_attributes(spent_cents: 420_00, available_cents: 2_049_13, over?: false)
      expect(budget).to have_attributes(income_cents: 12_345_67, spent_cents: 420_00)
    end
  end

  it "follows the salary as more of it comes in, with its subcategories, and leaves other income out" do
    confirm(1_000_00, Category.salary)
    confirm(1_000_00, create(:category, kind: "income", parent: Category.salary))
    confirm(500_00, create(:category, kind: "income"))

    expect(budget).to have_attributes(salary_cents: 2_000_00, income_cents: 2_500_00, provisional?: false, salary_month: month)
  end

  it "uses the last salary until this month's is in, and says so" do
    expect(budget).to have_attributes(salary_cents: 0, salary_month: nil, provisional?: true)

    confirm(1_000_00, Category.salary, on: Date.new(2026, 11, 5))
    expect(described_class.new(month)).to have_attributes(salary_cents: 1_000_00, salary_month: Date.new(2026, 11, 1), provisional?: true)
  end

  it "keeps past months as they were when the percentages change" do
    confirm(1_000_00, Category.salary, on: Date.new(2026, 11, 5))
    confirm(1_000_00, Category.salary)

    expect(BudgetPlan.changed(named("Metas").id => "60", named("Prazeres").id => "40").save).to be(true)

    expect(planned(described_class.new(month.prev_month))).to include("Metas" => 240_00, "Conforto" => 200_00)
    expect(planned(described_class.new(month))).to eq("Metas" => 600_00, "Prazeres" => 400_00)

    expect(BudgetPlan.changed(named("Metas").id => "100", named("Prazeres").id => "").save).to be(true)
    expect(planned(described_class.new(month))).to eq("Metas" => 1_000_00)
    expect(BudgetPlan.count).to eq(2)
  end

  it "refuses percentages that don't add up" do
    plan = BudgetPlan.changed(named("Metas").id => "50")

    expect(plan.save).to be(false)
    expect(plan.errors.full_messages).to eq(["os percentuais somam 50% e precisam somar 100%."])
  end

  it "adjusts one month without touching the others" do
    confirm(1_000_00, Category.salary, on: Date.new(2026, 11, 5))
    goals, home = named("Metas"), named("Custos Fixos")
    confirm(-300_01, goals)

    expect(budget.adjust(goals.id => "300,00", home.id => "")).to be(true)
    expect(line("Metas")).to have_attributes(planned_cents: 300_00, adjusted: true, over?: true, available_cents: -1)
    expect(budget.share_cents(goals)).to eq(240_00)
    expect(planned(described_class.new(month.prev_month))).to include("Metas" => 240_00)

    expect(budget.adjust(goals.id => "10", home.id => "muito")).to be(false)
    expect(BudgetAdjustment.sole.amount_cents).to eq(300_00)
    expect(described_class.new(month).adjust(goals.id => "")).to be(true)
    expect(BudgetAdjustment.count).to eq(0)
  end

  it "shows apart what has no part of the salary, and what is still to review" do
    gifts = create(:category, name: "Presentes")
    confirm(-50_00, gifts)
    pending = create(:entry, occurred_on: month)
    create(:entry, occurred_on: month, missing_since: 5.days.ago)

    expect(budget.others).to eq([[gifts, 50_00]])
    expect(budget.pending).to eq([pending])
  end

  it "leaves out what the bank took back, as a purchase written again with its final amount" do
    dinner = confirm(-100_00, named("Conforto"), missing_since: 1.day.ago)
    confirm(-110_00, named("Conforto"))
    confirm(1_000_00, Category.salary)
    confirm(1_000_00, Category.salary, missing_since: 5.days.ago)
    expect(budget).to have_attributes(salary_cents: 1_000_00, income_cents: 1_000_00, spent_cents: 210_00)

    dinner.update!(missing_since: 4.days.ago)
    expect(described_class.new(month).spent_cents).to eq(110_00)
  end

  it "says how much of an amount was used" do
    expect([[50, 200], [300, 200], [-10, 200], [5, 0], [0, 0]].map { |spent, planned| described_class.used_percent(spent, planned) }).
      to eq([25, 100, 0, 100, 0])
  end

  it "says how much of the month has gone by, only in the current one" do
    travel_to Time.zone.local(2026, 11, 15, 12)

    expect(described_class.new(Date.current).elapsed_percent).to eq(50)
    expect(described_class.new(Date.new(2026, 10, 1)).elapsed_percent).to be_nil
  end
end
