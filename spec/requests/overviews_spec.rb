# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Overview" do
  before { travel_to Time.zone.local(2026, 12, 20, 12) }

  def section(id) = page.at_css("[aria-labelledby=#{id}]")&.text&.squish

  it "invites to begin, and still remembers the bills" do
    get overview_path
    expect(page.at_css("h2").text).to eq("Nenhum lançamento ainda")
    expect(page.css("main section a").pluck("href")).to eq([new_bank_access_path, new_ofx_import_path, new_entry_path])
    expect([section("month"), section("payables")]).to all(be_nil)

    create(:payable, description: "Energia", due_day: 25)
    get overview_path
    expect(section("payables")).to include("Energia", "Vence em 25/12")
  end

  it "begins with the categories and the budget even if the hourly job came first" do
    stub_const("ENV", ENV.to_h.merge("ANTHROPIC_API_KEY" => "chave"))
    RefreshBanksJob.perform_now
    comfort = create(:category, name: "conforto")
    salary = create(:category, name: "Salário", kind: "income")
    get overview_path

    expect(response).to have_http_status(:ok)
    expect(Category.count).to eq(BudgetPlan::DEFAULT.size + Category::SYSTEM.size)
    expect(BudgetPlan.current.percent_of(comfort)).to eq(20)
    expect(Category.salary).to eq(salary)
  end

  it "works without a bank" do
    create(:entry)
    get overview_path

    expect(page.at_css("main a[href='#{review_path}']").text.squish).to eq("1 lançamento para revisar")
    expect(section("month")).to be_present
    expect(section("accounts")).to be_nil
    get review_path
    expect(page.at_css("main form[action='#{bank_update_path}']")).to be_nil
  end

  it "says what waits for the owner" do
    connection = create(:bank_connection, bank_name: "Banco Dois", status: "delayed")
    get overview_path
    expect(page.at_css("[role=alert]").text.squish).to start_with("Banco Dois · Ana ainda não atualizou")
    expect(page.text).to include("Tudo revisado", "Nada para pagar nos próximos 10 dias")

    account = create(:account, bank_connection: connection)
    create(:entry, account:, description: "NOVO")
    get overview_path
    expect(page.at_css("main a[href='#{review_path}']").text.squish).to eq("1 lançamento para revisar")

    create_list(:entry, 2, :confirmed, account:, description: "BAR", category: create(:category))
    create(:entry, account:, description: "BAR")
    get overview_path
    expect(page.at_css("main a[href='#{review_path}']").text.squish).to eq("2 lançamentos para revisar 1 já está marcado, é só confirmar")
  end

  it "shows how the month is going, and only what went over" do
    create(:bank_connection)
    Category.start
    create(:entry, :confirmed, amount_cents: 1_000_00, category: Category.salary)
    create(:entry, :confirmed, amount_cents: -250_00, category: Category.find_by!(name: "Metas"))
    get overview_path

    expect(section("month")).to include("Disponível R$ 750,00", "Gasto R$ 250,00", "Receita R$ 1.000,00", "Metas Passou R$ 10,00")
    expect(section("month")).not_to include("Conforto")
  end

  it "shows the balances and the bills of what is connected" do
    connection = create(:bank_connection)
    create(:account, name: "Conta Um", balance_cents: 1_234_56, bank_connection: connection)
    create(:account, name: "Conta Dois", balance_cents: -34_56, bank_connection: connection)
    create(:account, name: "Antiga", balance_cents: 9_00)
    get overview_path
    expect(section("accounts")).to eq("Contas Saldo somado R$ 1.200,00 •••• Conta Dois -R$ 34,56 •••• Conta Um R$ 1.234,56 ••••")
    expect(section("cards")).to be_nil

    card = create(:account, :card, name: "Cartão", last4: "1111", due_on: Date.new(2027, 1, 5), bank_connection: connection)
    create(:account, :card, name: "Vazio", bank_connection: connection)
    get overview_path
    expect(section("cards")).to eq("Cartões Cartão final 1111 · fatura aberta, vence em 05/01 – Vazio fatura aberta –")

    card.bills.create!(external_id: "a", due_on: Date.new(2026, 12, 28), total_cents: 50_00)
    get overview_path
    expect(section("cards")).to include("fatura fechada, vence em 28/12 R$ 50,00")
    expect(section("cards")).not_to include("paga")

    [20_00, 30_00].each { create(:entry, account: card, description: "PAGAMENTO RECEBIDO", amount_cents: it) }
    get overview_path
    expect(section("cards")).to include("fatura aberta, vence em 05/01 Fatura de dezembro paga")
  end
end
