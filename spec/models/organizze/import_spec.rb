# frozen_string_literal: true

require "rails_helper"

RSpec.describe Organizze::Import do
  let(:url) { "https://#{Organizze::Client::HOST}/rest/v2" }
  let(:import) { described_class.new(email: "ana@example.com", token: "abc", accounts: %w[checking-7 checking-8 card-7]) }
  let(:today) { Date.current }
  let(:categories) do
    [
      { id: 1, name: "Custos fixos", parent_id: nil }, { id: 2, name: "Mercado", parent_id: 1 }, { id: 3, name: "Salário", parent_id: nil },
      { id: 4, name: "Transferencia interna", parent_id: nil }, { id: 5, name: "Presentes", parent_id: nil }, { id: 6, name: "Dividendos", parent_id: nil },
      { id: 7, name: "Pagamento de Fatura", parent_id: nil }
    ]
  end

  def row(id, description, cents, category_id, **data)
    {
      id:, description:, amount_cents: cents, category_id:, date: today, account_id: 7, credit_card_id: nil, installment: 1,
      total_installments: 1, paid_credit_card_id: nil, oposite_transaction_id: nil, **data
    }
  end

  def stub_organizze(*transactions)
    { accounts: [{ id: 7, name: "Conta Um" }, { id: 8, name: nil }], credit_cards: [{ id: 7, name: "Gold" }], categories: }.
      each { |path, body| stub_request(:get, "#{url}/#{path}").to_return(body: body.to_json) }
    stub_request(:get, "#{url}/transactions").with(query: hash_including({})).to_return(body: "[]")
    stub_request(:get, "#{url}/transactions").with(query: hash_including("start_date" => today.beginning_of_month.to_s)).
      to_return(body: transactions.to_json)
  end

  before { Category.start }

  it "brings the categories and what was categorized with them" do
    stub_organizze(
      row(1, "Mercado Bom", -50_00, 2, credit_card_id: 7), row(2, "Sofá", -90_00, 1, installment: 2, total_installments: 3),
      row(3, "Salário", 1000_00, 3), row(4, "Ações", 5_00, 6), row(5, "", -7_00, 99), row(6, "Zero", 0, 1), row(7, "Futuro", -1, 1, date: today + 1)
    )

    expect(import.run).to be(true)
    expect(import.count).to eq(4)
    expect(Account.pluck(:kind, :name)).to contain_exactly(%w[card Gold], ["checking", "Conta Um"])

    entries = Entry.includes(category: :parent).index_by(&:organizze_id)
    expect(entries.transform_values { it.category&.full_name }).
      to eq("1" => "Custos Fixos › Mercado", "2" => "Custos Fixos", "3" => "Salário", "4" => "Dividendos", "5" => nil)
    expect(entries["2"]).to have_attributes(installment: 2, installments: 3, confirmed?: true, proposed_group: nil)
    expect(entries["4"].category).to be_income
    expect(entries["5"]).to have_attributes(description: "Sem descrição", confirmed?: false)
    expect(Entry.to_review).to be_empty
    expect(Entry::Learning.new([entries["1"]]).proposal_for(entries["1"]).category.name).to eq("Mercado")
  end

  it "brings only the accounts and cards that were chosen, after showing what there is" do
    stub_organizze(row(1, "Bar", -5_00, 1), row(2, "Bar", -5_00, 1, account_id: 8), row(3, "Bar", -5_00, 1, credit_card_id: 7))

    import.accounts = nil
    expect(import.run).to be(false)
    expect(import.errors).to be_empty
    expect(import.options.map { [it.key, it.name] }).to eq([["checking-7", "Conta Um"], ["checking-8", "Conta do Organizze"], ["card-7", "Gold"]])

    import.accounts = [""]
    expect(import.run).to be(false)
    expect(import.errors[:base]).to eq(["Escolha ao menos uma conta ou um cartão."])

    import.accounts = ["", "card-7"]
    expect(import.run).to be(true)
    expect(Entry.pluck(:organizze_id)).to eq(["3"])
  end

  it "knows what is neither spending nor income" do
    stub_organizze(
      row(1, "Transferência", -100_00, 5, oposite_transaction_id: 2), row(2, "Transferência", 100_00, 5, account_id: 8, oposite_transaction_id: 1),
      row(3, "Fatura", -50_00, 5, paid_credit_card_id: 7), row(4, "Pix Bia", -20_00, 4), row(5, "Sem par", -20_00, 5, oposite_transaction_id: 90),
      row(6, "Cartão Azul", -30_00, 7)
    )
    import.run

    entries = Entry.includes(:category, :account).index_by(&:organizze_id)
    expect(entries.transform_values { it.category.key }).
      to eq("1" => "transfer", "2" => "transfer", "3" => "bill_payment", "4" => "transfer", "5" => "transfer", "6" => "bill_payment")
    expect(entries["1"].counterpart_id).to eq(entries["2"].id)
    expect(entries["5"].counterpart_id).to be_nil
    expect(entries["2"].account.name).to eq("Conta do Organizze")
  end

  it "keeps apart two accounts that got the same amount on the same day" do
    stub_organizze(row(1, "Salário", 1000_00, 3), row(2, "Salário", 1000_00, 3, account_id: 8))

    2.times { import.run }

    expect(Account.all.map { it.entries.pluck(:organizze_id) }).to contain_exactly(["1"], ["2"])
  end

  it "leaves where it is what moved to another account there since the last time" do
    rows = %w[Luz Bar Café Pão].map.with_index(1) { |name, id| row(id, name, -id * 10_00, 1) }
    stub_organizze(*rows)
    import.run

    stub_organizze(*rows.first(3), rows.last.merge(credit_card_id: 7), row(5, "Feira", -50_00, 1))
    expect(import.run).to be(true)
    expect(import.count).to eq(1)
    expect(Account.sole.entries.pluck(:organizze_id)).to match_array(%w[1 2 3 4 5])
  end

  it "keeps one entry of what the bank also brought, and what was already decided here" do
    account = create(:account, external_id: "banco")
    waiting = create(:entry, account:, external_id: "a", description: "MERCADO BOM 12", amount_cents: -50_00, occurred_on: today - 1, card_last4: "2222")
    decided = create(:entry, :confirmed, account:, external_id: "b", description: "BAR", amount_cents: -20_00)
    stub_organizze(row(1, "Mercado Bom", -50_00, 2), row(2, "Bar", -20_00, 5))

    2.times { expect(import.run).to be(true) }

    expect(Entry.count).to eq(2)
    expect(waiting.reload).to have_attributes(organizze_id: "1", card_last4: "2222", description: "MERCADO BOM 12", category: Category.find_by!(name: "Mercado"))
    expect { decided.reload }.not_to change(decided, :category_id)
    expect(import.count).to eq(0)
  end

  it "brings everything or nothing" do
    categories << { id: 9, name: "", parent_id: nil }
    stub_organizze(row(1, "Luz", -10_00, 1), row(2, "Bar", -20_00, 9))

    expect { import.run }.to raise_error(ActiveRecord::RecordInvalid)
    expect([Account.count, Entry.count]).to eq([0, 0])
  end

  it "says what went wrong, and brings nothing" do
    expect(described_class.new.run).to be(false)

    { 401 => /recusou esse e-mail ou token/, 500 => /Não foi possível falar/ }.each do |status, message|
      stub_request(:get, "#{url}/accounts").to_return(status:)
      expect(import.run).to be(false)
      expect(import.errors[:base].sole).to match(message)
    end
    [Timeout::Error, Net::HTTPBadResponse].each do |failure|
      stub_request(:get, "#{url}/accounts").to_raise(failure)
      expect(import.run).to be(false)
    end
  end
end
