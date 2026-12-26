# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Entries" do
  before { travel_to Time.zone.local(2026, 12, 20, 12) }

  let(:account) { create(:account, name: "Conta Um") }
  let(:market) { create(:category, name: "Mercado") }

  def typed(**changes)
    {
      entry: {
        description: "Feira", amount: "32,50", direction: "out", occurred_on: "2026-12-18", account_id: account.id,
        category_id: market.id, **changes
      }
    }
  end

  def errors = page.css("main form p[id$=-error]").map { it.text.squish }

  def found(**params)
    get(entries_path, params:)
    page.css("li[id^=entry-] p:first-child").map(&:text)
  end

  it "shows a category in the color of the one it is in" do
    home = create(:category, name: "Casa")
    create(:entry, :confirmed, category: home)
    create(:entry, :confirmed, category: create(:category, name: "Aluguel", parent: home))

    get entries_path

    expect(page.css("li[id^=entry-]").map { it.inner_html[/bg-tone-\w+/] }.uniq).to match([/\Abg-tone-[1-8]\z/])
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
    expect(found(month: "all", q: "aluguel 13")).to eq(["ALUGUEL 12"])
    expect(found(month: "all", q: " 12 ")).to eq(["ALUGUEL 12"])
    expect(found(category: home.id)).to eq(["ALUGUEL 12"])
    expect(page.text.squish).to include("1 lançamento Total -R$ 10,00")
    expect(found(category: "none")).to eq(["BAR"])
    expect(found(account: account.id, category: "")).to eq(["ALUGUEL 12"])
    expect(found(q: "nada")).to be_empty
    expect(page.text).to include("Nenhum lançamento encontrado.")
    expect(page.css("#month option").map(&:text)).to eq(["Dezembro de 2026", "Novembro de 2026", "Todos os meses"])
  end

  it "goes from month to month, keeping the other filters" do
    create(:entry, account:, occurred_on: Date.new(2026, 11, 3))
    get entries_path(account: account.id)
    expect(page.at_css("[aria-label='Mês seguinte']")).to be_nil
    expect(page.at_css("[aria-label='Mês anterior']")["href"]).to eq(entries_path(account: account.id, month: "2026-11"))

    get entries_path(account: account.id, month: "2026-11")
    expect(page.at_css("[aria-label='Mês anterior']")).to be_nil
    expect(page.at_css("[aria-label='Mês seguinte']")["href"]).to eq(entries_path(account: account.id, month: "2026-12"))

    get entries_path(month: "all")
    expect(page.at_css("nav[aria-label=Mês]").text.squish).to eq("Todos os meses")
    expect(page.at_css("details[open]")).to be_present
  end

  it "opens when everything is still to come" do
    create(:entry, account:, occurred_on: Date.current.tomorrow)
    expect(found).to eq([Entry.sole.description])
    expect(page.at_css("[aria-label='Mês anterior']")).to be_nil
  end

  it "puts them under the day they count in, and says when it was another" do
    create(:entry, account:, external_id: "a", occurred_on: Date.current)
    create(:entry, account:, external_id: "b", occurred_on: Date.new(2026, 12, 2), counted_on: Date.new(2026, 12, 15))
    get entries_path

    expect(page.css("main h2").map(&:text)).to start_with("Hoje", "Terça-feira, 15/12")
    expect(page.css("li[id^=entry-]").map { it.text.squish }).to match([a_string_ending_with("Escolher categoria Conta Um"), a_string_ending_with("02/12 · Conta Um")])
  end

  it "shows only so many" do
    stub_const("EntriesController::LIMIT", 1)
    create_list(:entry, 2, account:)

    expect(found.size).to eq(1)
    expect(page.text).to include("2 lançamentos (os 1 mais recentes na lista)")
  end

  it "takes what is typed, already confirmed" do
    get new_entry_path
    expect(response).to redirect_to(new_account_path(for: "entry"))

    account
    get new_entry_path(account: account.id)
    expect(page.at_css("#entry_account_id option[selected]").text).to eq("Conta Um")
    expect(page.at_css("#entry_occurred_on")["value"]).to eq("2026-12-20")
    expect(page.css("#entry_category_id optgroup").pluck("label")).to eq(["Despesas", "Receitas", "Nem gasto nem receita"])

    post entries_path, params: typed
    expect(response).to redirect_to(entries_path(month: "2026-12"))
    expect(Entry.sole).to have_attributes(
      description: "Feira", amount_cents: -32_50, occurred_on: Date.new(2026, 12, 18), counted_on: Date.new(2026, 12, 18),
      category: market, confirmed?: true, learned_at: Time.current, proposed_group: nil
    )
    post entries_path, params: typed(direction: "in", category_id: Category.salary.id, amount: "1.200")
    expect(Entry.last.amount_cents).to eq(1_200_00)
  end

  it "says what is wrong in what is typed" do
    create(:account)
    post entries_path, params: typed(description: "", amount: "", occurred_on: "", account_id: "", category_id: "")
    expect(response).to have_http_status(:unprocessable_content)
    expect(errors).to eq(["Informe o valor.", "Informe o que foi.", "Informe a data.", "Escolha a categoria.", "Escolha a conta ou o cartão."])

    post entries_path, params: typed(amount: "abc", occurred_on: "2026-12-21", category_id: Category.salary.id)
    expect(errors).to match([/\AInforme um número/, /\AEssa data ainda não chegou/, /\AEssa categoria é de receita/])
    expect(page.at_css("#entry_amount")["value"]).to eq("abc")
    expect(Entry.count).to eq(0)
  end

  it "corrects and removes what was typed, and nothing else" do
    feira = create(:entry, :confirmed, account:, description: "Feira", category: market)
    from_file = create(:entry, account:, ofx_id: "a")
    get entries_path
    expect(page.at_css("#entry-#{feira.id} a")["href"]).to eq(edit_entry_path(feira))
    expect(page.at_css("#entry-#{from_file.id} a")).to be_nil

    get edit_entry_path(feira)
    expect(page.at_css("#entry_amount")["value"]).to eq("10,00")
    patch entry_path(feira), params: typed(description: "")
    expect(response).to have_http_status(:unprocessable_content)
    expect(page.at_css("h1").text).to eq("Feira")
    other = create(:category)
    patch entry_path(feira), params: typed(description: "Sacolão", category_id: other.id)
    expect(feira.reload).to have_attributes(description: "Sacolão", amount_cents: -32_50, category: other)

    refund = create(:entry, :confirmed, account:, amount_cents: 5_00)
    get edit_entry_path(refund)
    expect(page.at_css("input[type=radio][checked]")["value"]).to eq("in")
    delete entry_path(feira)
    expect(response).to redirect_to(entries_path(month: "2026-12"))
    get edit_entry_path(from_file)
    expect(response).to have_http_status(:not_found)
    expect(Entry.all).to contain_exactly(from_file, refund)
  end

  it "lets go only of what the bank took back" do
    gone = create(:entry, :confirmed, description: "SUMIU", external_id: "a", missing_since: 5.days.ago)
    here = create(:entry, external_id: "b")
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
