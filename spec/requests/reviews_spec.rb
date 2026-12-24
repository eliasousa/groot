# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Review" do
  let(:account) { create(:account, name: "Conta Um", last4: "9999") }
  let(:market) { create(:category, name: "Mercado") }

  before { create(:bank_connection, status: "updated") }

  def row(entry) = page.at_css("#item-#{entry.id}")

  it "invites to connect a bank, and to rest when there is nothing" do
    get review_path
    expect(page.at_css("h2").text).to eq("Tudo revisado")

    BankAccess.destroy_all
    get review_path
    expect(page.at_css("h2").text).to eq("Nenhum banco conectado")
  end

  it "says what to do about a bank that stopped" do
    create(:bank_connection, bank_name: "Banco Dois", status: "reauthorize", bank_updated_at: Time.zone.local(2026, 12, 1, 6))
    create(:bank_connection, bank_name: nil, status: "credentials")

    get review_path

    expect(page.css("[role=alert]").map { it.text.squish }).to contain_exactly(
      /\ABanco Dois · Ana: O banco pede uma nova autorização.+passport\.pluggy\.ai.+Atualizado pelo banco em 01 de dezembro/,
      /\ABanco novo · Ana: O Pluggy recusou o acesso.+Ainda não trouxe nada/
    )
  end

  it "shows each one with its proposal and the reason" do
    create_list(:entry, 3, :confirmed, account:, description: "MERCADO BOM", card_last4: "1111", category: market)
    create(:entry, :confirmed, account:, description: "UBER", category: market)
    create(:entry, :confirmed, account:, description: "UBER", category: create(:category, name: "Viagens"), learned_at: 1.day.ago)
    certain = create(:entry, account:, description: "Mercado Bom 42", card_last4: "1111", amount_cents: -1234_56, occurred_on: Date.current)
    other_card = create(:entry, account:, description: "Mercado Bom 42", card_last4: "2222")
    tie = create(:entry, account:, description: "UBER 1")
    guess = create(:entry, account:, description: "NOVA", guessed_category: market)
    unknown = create(:entry, account:, description: "OUTRA", amount_cents: 5_00, installment: 2, installments: 3, purchased_on: Date.new(2026, 11, 2))

    get review_path

    expect(row(certain).text.squish).to include("R$ 1.234,56", "Conta Um · final 1111", "Você usou Mercado nas 3 últimas vezes neste cartão.")
    expect(row(certain).at_css("input[type=checkbox]").to_h).to include("name" => "choices[#{certain.id}]", "value" => market.id.to_s, "checked" => "checked")
    expect(row(other_card).text).to include("Você usou Mercado nas 3 últimas vezes.")
    expect(row(tie).text).to include("Você usou Mercado em 1 das 2 últimas vezes.")
    expect(row(guess).text).to include("Palpite da IA.", "Aceitar")
    expect(row(unknown).text.squish).to include("+R$ 5,00", "final 9999 · parcela 2/3 · compra em 02/11", "Sem proposta.").and exclude("Aceitar")
    expect(row(unknown).at_css("input[type=checkbox]")["checked"]).to be_nil
    expect(page.css("h2").map { it.text.squish }.first(3)).to eq(["Certeza 2", "Sugestão 1", "Novo 2"])
  end

  it "explains a card, a bill payment and a transfer" do
    create_list(:entry, 5, :confirmed, account:, card_last4: "2222", category: market)
    by_card = create(:entry, account:, description: "NOVA", card_last4: "2222")
    bill = create(:entry, account:, description: "PAGAMENTO FATURA")
    out = create(:entry, account:, description: "PIX", amount_cents: -77_00)
    arrived = create(:entry, description: "PIX", amount_cents: 77_00)
    create(:entry, occurred_on: 3.months.ago, account: create(:account, review_since: Date.current))

    get review_path

    expect(row(by_card).text).to include("5 das 5 compras do final 2222 foram para Mercado.")
    expect(row(bill).text).to include("Parece o pagamento de uma fatura")
    expect(page.at_css("#item-#{out.id}-#{arrived.id}").text).to include("Confirmar transferência", "Não é transferência", "O mesmo valor saiu")
    expect(page.text).to include("1 lançamento anterior está sem categoria")
  end

  it "confirms what was on the screen" do
    entries = create_list(:entry, 2, account:)

    post confirmations_path, params: { choices: { entries.first.id => market.id } }, headers: { "Referer" => entries_url(month: "all") }

    expect(response).to redirect_to(entries_url(month: "all"))
    expect(entries.map { it.reload.category }).to eq([market, nil])
  end

  it "gives the same category to many" do
    entries = create_list(:entry, 2, account:)

    post confirmations_path, params: { keys: entries.map(&:id), category_id: market.id }

    expect(response).to redirect_to(review_path)
    expect(entries.map { it.reload.category }).to all(eq(market))
    post confirmations_path
    expect(response).to redirect_to(review_path)
  end

  it "takes a transfer apart when it isn't one" do
    out, arrived = create(:entry, amount_cents: -7_00), create(:entry, amount_cents: 7_00)

    post transfer_refusals_path, params: { key: "#{out.id}-#{arrived.id}" }

    expect(Review.new.items.map(&:pair?)).to eq([false, false])
  end

  it "updates the banks when asked" do
    BankConnection.sole.update!(item_id: "11111111-2222-4333-8444-555555555555")
    stub_bank("11111111-2222-4333-8444-555555555555", { bank_account => [transaction("a", "LOJA", -1)] })
    post bank_update_path
    expect(flash[:notice]).to eq("Bancos atualizados.")
    expect(Entry.count).to eq(1)

    stub_item("11111111-2222-4333-8444-555555555555", status: "LOGIN_ERROR")
    post bank_update_path
    expect(flash[:alert]).to include("Nem todos os bancos atualizaram.")
  end

  it "shows how much it gets right" do
    get accuracy_path
    expect(page.text).to include("Os acertos aparecem aqui")

    create(:entry, :confirmed, category: market, proposed_category: market, proposed_group: "certain")
    get accuracy_path
    expect(page.at_css("tbody tr").text.squish).to include("100% 1 de 1 – –")
  end
end
