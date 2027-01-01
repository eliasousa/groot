# frozen_string_literal: true

require "rails_helper"

RSpec.describe Account do
  let(:card) { create(:account, :card, due_on: Date.new(2027, 1, 5)) }

  before { travel_to Time.zone.local(2026, 12, 20, 12) }

  def buy(cents, month, **) = create(:entry, account: card, amount_cents: cents, bill_month: month, **)

  it "shows the bill that closed and isn't due yet" do
    card.bills.create!(external_id: "a", due_on: Date.new(2026, 12, 28), total_cents: 500_00)

    expect(card.current_bill).to have_attributes(due_on: Date.new(2026, 12, 28), total_cents: 500_00, closed: true)
  end

  it "goes on to the open one when the one that closed is paid" do
    card.update!(due_on: Date.new(2026, 12, 28))
    last = card.bills.create!(external_id: "a", due_on: Date.new(2026, 12, 28), total_cents: 500_00)
    buy(-500_00, Date.new(2026, 12, 1), bill: last)
    buy(-10_00, Date.new(2027, 1, 1))
    expect(card.reload.current_bill).to have_attributes(closed: true, paid: nil)

    buy(200_00, Date.new(2027, 1, 1), description: "Pagamento recebido")
    buy(300_00, Date.new(2027, 1, 1), description: "PIX BANCO", category: Category.bill_payment, confirmed_at: Time.current)
    # The bank still says when the paid one was due.
    expect(card.reload.current_bill).to have_attributes(due_on: Date.new(2027, 1, 28), total_cents: 10_00, closed: false, paid: last)

    travel_to Time.zone.local(2027, 1, 3, 12)
    expect(card.reload.current_bill).to have_attributes(closed: false, paid: last)
  end

  it "adds up the open one while there is none" do
    last = card.bills.create!(external_id: "a", due_on: Date.new(2026, 12, 5), total_cents: 500_00)
    buy(-10_00, Date.new(2027, 1, 1))
    buy(3_00, Date.new(2027, 1, 1))
    buy(500_00, Date.new(2027, 1, 1), operation_type: "PAGAMENTO_FATURA")
    buy(-20_00, Date.new(2027, 2, 1))
    buy(-40_00, Date.new(2026, 12, 1), bill: last)
    buy(-50_00, Date.new(2026, 12, 1))

    expect(card.reload.current_bill).to have_attributes(due_on: Date.new(2027, 1, 5), total_cents: 7_00, closed: false)
  end

  it "adds up the open one when the bank calls it by the month it closes" do
    last = card.bills.create!(external_id: "a", due_on: Date.new(2026, 12, 5), total_cents: 500_00)
    buy(-500_00, Date.new(2026, 11, 1), bill: last)
    buy(-60_00, Date.new(2026, 11, 1))
    buy(-10_00, Date.new(2026, 12, 1))
    buy(-5_00, Date.new(2026, 12, 1), description: "PAG*CARTAO PRESENTE")
    buy(3_00, Date.new(2026, 12, 1), description: "ESTORNO LOJA")
    buy(500_00, Date.new(2026, 12, 1), description: "PAGAMENTO DE FATURA", operation_type: "PAGAMENTO")
    buy(-20_00, Date.new(2027, 1, 1))

    expect(card.reload.current_bill).to have_attributes(due_on: Date.new(2027, 1, 5), total_cents: 12_00, closed: false)
  end

  it "doesn't guess the open one when nothing says how the bank calls its bills" do
    card.bills.create!(external_id: "a", due_on: Date.new(2026, 12, 5), total_cents: 500_00)
    buy(-10_00, Date.new(2026, 12, 1))

    expect(card.reload.current_bill.total_cents).to be_nil
  end

  it "says what it knows when the bank says little" do
    expect(card.current_bill).to have_attributes(due_on: Date.new(2027, 1, 5), total_cents: nil)

    card.update!(due_on: Date.new(2026, 11, 5))
    expect(card.current_bill.due_on).to be_nil
    card.bills.create!(external_id: "a", due_on: Date.new(2026, 10, 5), total_cents: 1)
    expect(card.reload.current_bill.due_on).to eq(Date.new(2027, 1, 5))
  end
end
