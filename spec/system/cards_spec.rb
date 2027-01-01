# frozen_string_literal: true

require "rails_helper"

RSpec.describe "The bill of a card" do
  before { travel_to Time.zone.local(2026, 12, 20, 12) }

  it "gives way to the open one when it is paid" do
    card = create(:account, :card, name: "Cartão Gold", last4: "1111", bank_connection: create(:bank_connection, bank_updated_at: Time.current))
    closed = card.bills.create!(external_id: "a", due_on: Date.new(2026, 12, 28), total_cents: 1_234_50)
    create(:entry, :confirmed, account: card, amount_cents: -1_234_50, bill: closed, bill_month: Date.new(2026, 12, 1), occurred_on: Date.new(2026, 12, 2))
    create(:entry, :confirmed, account: card, amount_cents: -89_90, bill_month: Date.new(2027, 1, 1))

    visit overview_path
    within("section", text: "Cartões") do
      expect(page).to have_text("fatura fechada, vence em 28/12")
      expect(page).to have_text("R$ 1.234,50")
      expect(page).to have_no_text("paga")
    end

    create(:entry, :confirmed, account: card, description: "PAGAMENTO RECEBIDO", amount_cents: 1_234_50, category: Category.bill_payment)
    visit overview_path
    within("section", text: "Cartões") do
      expect(page).to have_text("fatura aberta, vence em 28/01")
      expect(page).to have_text("Fatura de dezembro paga")
      expect(page).to have_text("R$ 89,90")
    end
  end
end
