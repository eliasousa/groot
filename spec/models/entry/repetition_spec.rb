# frozen_string_literal: true

require "rails_helper"

RSpec.describe Entry::Repetition do
  before { travel_to Time.zone.local(2027, 4, 30, 12) }

  let(:account) { create(:account) }
  let(:category) { create(:category) }

  def repeating(day, **)
    create(:entry, :confirmed, account:, category:, description: "Aluguel", occurred_on: day, repeat_day: day.day,
                               repeats_on: described_class.next_day(day, day.day), **)
  end

  def days = Entry.order(:occurred_on, :id).pluck(:occurred_on)

  it "writes every month whose day came, going back to its day after a short month" do
    first = repeating(Date.new(2027, 1, 31))

    2.times { Entry.repeat_due }

    expect(days).to eq([first.occurred_on, Date.new(2027, 2, 28), Date.new(2027, 3, 31), Date.new(2027, 4, 30)])
    expect(Entry.pluck(:description, :amount_cents, :category_id, :account_id).uniq).to eq([["Aluguel", -10_00, category.id, account.id]])
    expect(Entry.all).to all(be_confirmed)
    expect(Entry.where.not(repeats_on: nil).sole).to have_attributes(occurred_on: Date.current, counted_on: Date.current, repeats_on: Date.new(2027, 5, 31))
  end

  it "ends in the last installment" do
    repeating(Date.new(2027, 1, 10), installment: 2, installments: 4)

    Entry.repeat_due

    expect(Entry.order(:occurred_on).pluck(:installment, :installments)).to eq([[2, 4], [3, 4], [4, 4]])
    expect(Entry.where.not(repeats_on: nil)).to be_empty
  end

  it "goes on from what a statement brought a few days early, instead of writing it twice" do
    repeating(Date.new(2027, 3, 30), installment: 1, installments: 3)
    early = create(:entry, account:, description: "ALUGUEL", occurred_on: Date.new(2027, 4, 27), ofx_id: "a")
    create(:entry, account:, description: "Feira", occurred_on: Date.new(2027, 4, 30), ofx_id: "b")

    expect { Entry.repeat_due }.not_to change(Entry, :count)
    expect(early.reload).to have_attributes(category:, confirmed?: true, installment: 2, installments: 3, repeats_on: Date.new(2027, 5, 30))
  end

  it "keeps the category already given to what a statement brought" do
    repeating(Date.new(2027, 3, 30))
    early = create(:entry, :confirmed, account:, description: "ALUGUEL", occurred_on: Date.new(2027, 4, 27), ofx_id: "a")

    expect { Entry.repeat_due }.not_to(change { early.reload.category })
  end

  it "writes both of two that look the same" do
    2.times { repeating(Date.new(2027, 2, 15)) }

    Entry.repeat_due

    expect(days.tally.values).to eq([2, 2, 2])
    expect(Entry.where.not(repeats_on: nil).count).to eq(2)
  end

  it "doesn't repeat twice when it is asked for again in an older one" do
    repeating(Date.new(2027, 2, 15))
    Entry.repeat_due
    Entry.order(:occurred_on).first.update!(repeats_on: Date.new(2027, 3, 15))

    Entry.repeat_due

    expect(days).to eq([Date.new(2027, 2, 15), Date.new(2027, 3, 15), Date.new(2027, 4, 15)])
    expect(Entry.where.not(repeats_on: nil).sole.repeats_on).to eq(Date.new(2027, 5, 15))
  end

  it "goes on after a statement brings it, and stops when a connected bank does" do
    entry = repeating(Date.new(2027, 4, 15))

    entry.receive(build(:entry, description: "PIX IMOBILIARIA", ofx_id: "a", occurred_on: Date.new(2027, 4, 15)))
    expect(entry.reload).to have_attributes(description: "PIX IMOBILIARIA", repeats?: true)
    entry.receive(build(:entry, external_id: "a", occurred_on: Date.new(2027, 4, 15)))
    expect(entry.reload).not_to be_repeats
  end
end
