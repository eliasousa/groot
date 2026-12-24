# frozen_string_literal: true

require "rails_helper"

RSpec.describe Payable::Calendar do
  let(:calendar) { described_class.new }

  before { travel_to Time.zone.local(2026, 12, 24, 12) }

  def pay(cents, date, description = "PAGAMENTO", **)
    create(:entry, amount_cents: -cents, occurred_on: date, description:, **)
  end

  def pressing = described_class.new.pressing.map(&:date)

  it "shows what is due in the next days, from the day the bill was added, and what is late" do
    create(:payable, due_day: 20)
    near = create(:payable, due_day: 3)
    expect(calendar.pressing.map { [it.payable, it.date, it.late?] }).to eq([[near, Date.new(2027, 1, 3), false]])

    travel_to Time.zone.local(2027, 1, 21, 12)
    expect(pressing).to eq([Date.new(2027, 1, 3), Date.new(2027, 1, 20)])
  end

  it "is due on the last day of a shorter month" do
    expect(build(:payable, due_day: 31).due_on(Date.new(2027, 2, 1))).to eq(Date.new(2027, 2, 28))
  end

  it "is paid by what the bank shows with the same amount, once" do
    create(:payable, due_day: 3)
    pay(200_01, Date.new(2026, 12, 30))
    pay(200_00, Date.new(2026, 12, 23))
    expect(pressing).to eq([Date.new(2027, 1, 3)])

    paid = pay(200_00, Date.new(2027, 1, 1))
    expect(calendar.pressing).to be_empty
    due, last = calendar.rows.values.sole
    expect(due.date).to eq(Date.new(2027, 2, 3))
    expect(last.entry).to eq(paid)
  end

  it "is paid by about the same amount when the name is the one expected" do
    create(:payable, description: "Aulas", bank_text: "Carlos Pereira", due_day: 3, amount: "850")
    pay(400_00, Date.new(2027, 1, 1), "PIX ENVIADO Carlos Pereira Lima")
    pay(850_00, Date.new(2027, 1, 1), "PIX ENVIADO Rosa")
    expect(pressing.size).to eq(1)

    pay(1_200_00, Date.new(2027, 1, 1), "PIX ENVIADO Carlos Pereira Lima")
    expect(pressing).to be_empty
  end

  it "isn't paid by what the bank took back, nor by what came in" do
    create(:payable, due_day: 3)
    pay(200_00, Date.new(2027, 1, 1), missing_since: 5.days.ago)
    pay(-200_00, Date.new(2027, 1, 1))

    expect(pressing.size).to eq(1)
  end

  it "has nothing without bills" do
    expect([calendar.pressing, calendar.rows]).to eq([[], {}])
  end
end
