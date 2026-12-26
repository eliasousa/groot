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

  it "finds a name only as whole words, whatever the numbers beside it" do
    create(:payable, description: "Gás", due_day: 3, amount: "120")
    create(:payable, description: "Celular", bank_text: "Tim 12/26", due_day: 3, amount: "50")
    pay(100_00, Date.new(2027, 1, 2), "POSTO GASOLINA")
    pay(42_00, Date.new(2027, 1, 2), "ULTIMA HORA")
    expect(pressing.size).to eq(2)

    pay(130_00, Date.new(2027, 1, 2), "CIA DE GAS")
    pay(55_00, Date.new(2027, 1, 2), "TIM*01/27")
    expect(pressing).to be_empty
  end

  describe "with bills of the same amount" do
    def open = described_class.new.pressing.map { it.payable.description }

    before do
      %w[Ana Bia].each { create(:payable, description: it, due_day: 3) }
      create(:payable, description: "Sol", bank_text: "Imobiliária Sol", due_day: 3)
    end

    it "gives a payment to one of them only, and first to the one with its name" do
      pay(200_00, Date.new(2027, 1, 2), "PIX IMOBILIARIA SOL")
      expect(open).to eq(%w[Ana Bia])

      pay(200_00, Date.new(2027, 1, 3))
      expect(open).to eq(%w[Bia])
    end

    it "leaves the payment to the others when the owner said one was paid" do
      Payable.find_by!(description: "Ana").settlements.create!(month: Date.new(2027, 1, 1))
      pay(200_00, Date.new(2027, 1, 3))

      expect(open).to eq(%w[Sol])
    end
  end

  it "has nothing without bills" do
    expect([calendar.pressing, calendar.rows]).to eq([[], {}])
  end
end
