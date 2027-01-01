# frozen_string_literal: true

require "rails_helper"

RSpec.describe Bill do
  let(:card) { create(:account, :card) }
  let(:checking) { create(:account) }
  let(:bill) { card.bills.create!(external_id: "a", due_on: Date.new(2026, 12, 28), total_cents: 500_00) }

  def entry(cents, account: card, on: Date.new(2026, 12, 20), **)
    create(:entry, account:, amount_cents: cents, occurred_on: on, description: "PAGAMENTO", **)
  end

  it "is paid when the card shows all of it, even in parts" do
    expect(bill).not_to be_paid
    entry(200_00)
    expect(bill).not_to be_paid
    entry(300_00, on: Date.new(2027, 1, 9))
    expect(bill).to be_paid
  end

  it "isn't paid by what was given back, what is of another month or what the bank took back" do
    entry(500_00, description: "ESTORNO LOJA")
    entry(500_00, on: Date.new(2026, 12, 12))
    entry(500_00, on: Date.new(2027, 1, 10))
    entry(500_00, external_id: "a", missing_since: 5.days.ago)

    expect(bill).not_to be_paid
  end

  it "is paid by what left another account with the exact amount" do
    entry(-500_00, account: checking, description: "PIX LOJA")
    entry(-499_00, account: checking, operation_type: "PAGAMENTO_FATURA")
    expect(bill).not_to be_paid

    entry(-500_00, account: checking, operation_type: "PAGAMENTO_FATURA")
    expect(bill).to be_paid
  end

  it "takes the word of the owner for what has another name" do
    entry(-500_00, account: checking, description: "PIX BANCO", category: Category.bill_payment, confirmed_at: Time.current)

    expect(bill).to be_paid
  end
end
