# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Entries" do
  before { travel_to Time.zone.local(2026, 12, 20, 12) }

  let(:account) { create(:account, name: "Conta Um", balance_cents: 1_234_56) }

  def found(**params)
    get(entries_path, params:)
    page.css("li[id^=entry-] p:first-child").map(&:text)
  end

  it "searches and filters" do
    home = create(:category, name: "Casa")
    rent = create(:category, name: "Aluguel", parent: home)
    create(:entry, :confirmed, account:, description: "ALUGUEL 12", category: rent)
    create(:entry, :confirmed, account:, description: "Pão & Cia", category: create(:category), occurred_on: Date.new(2026, 11, 3))
    create(:entry, description: "BAR")
    create(:entry, description: "TV", counted_on: Date.new(2027, 1, 3))

    expect(found).to eq(["BAR", "ALUGUEL 12"])
    expect(found(month: "2026-11")).to eq(["Pão & Cia"])
    expect(found(month: "all")).to eq(["BAR", "ALUGUEL 12", "Pão & Cia"])
    expect(found(month: "all", q: "pao cia")).to eq(["Pão & Cia"])
    expect(found(category: home.id)).to eq(["ALUGUEL 12"])
    expect(page.text.squish).to include("1 lançamento Total -R$ 10,00")
    expect(found(category: "none")).to eq(["BAR"])
    expect(found(account: account.id, category: "")).to eq(["ALUGUEL 12"])
    expect(found(q: "nada")).to be_empty
    expect(page.text).to include("Nenhum lançamento encontrado.")
    expect(page.css("#month option").map(&:text)).to eq(["Dezembro de 2026", "Novembro de 2026", "Todos os meses"])
  end

  it "shows only so many" do
    stub_const("EntriesController::LIMIT", 1)
    create_list(:entry, 2, account:)

    expect(found.size).to eq(1)
    expect(page.text).to include("2 lançamentos (os 1 mais recentes na lista)")
  end

  it "shows the balances and the bills" do
    account.update!(bank_connection: create(:bank_connection))
    card = create(:account, :card, name: "Cartão", last4: "1111", due_on: Date.new(2027, 1, 5))
    create(:account, :card, name: "Vazio")
    get entries_path

    rows = page.css("[aria-label='Contas e cartões'] li").map { it.text.squish }
    expect(rows).to match([
      "Conta Um Saldo R$ 1.234,56 ••••", "Cartão · final 1111 Fatura aberta · vence em 05/01 · sem conexão com o banco –",
      "Vazio Fatura aberta · sem conexão com o banco –"
    ])

    card.bills.create!(external_id: "a", due_on: Date.new(2026, 12, 28), total_cents: 50_00)
    get entries_path
    expect(page.text.squish).to include("Fatura fechada · vence em 28/12")
  end

  it "lets go only of what the bank took back" do
    gone = create(:entry, :confirmed, description: "SUMIU", missing_since: 5.days.ago)
    here = create(:entry)
    get entries_path
    expect(page.at_css("#entry-#{gone.id}").text).to include("O banco não mostra mais", "Remover")
    expect(page.at_css("#entry-#{here.id}").text).not_to include("Remover")

    delete entry_path(gone)
    expect(flash[:notice]).to eq("SUMIU removido.")
    delete entry_path(here)
    expect(response).to have_http_status(:not_found)
    expect(Entry.all).to eq([here])
  end
end
