# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Areas" do
  def menu = page.css("nav[aria-label=Principal] a").map { it.text.squish }

  it "opens in investments, and then in the last one used" do
    get root_path
    expect(response).to redirect_to(portfolio_path)

    get review_path
    expect(menu).to eq(["Início", "Lançamentos", "Revisar", "Orçamento", "Contas a pagar", "Categorias", "Conexões", "Acertos", "Mais"])
    get root_path
    expect(response).to redirect_to(overview_path)

    get goals_path
    expect(menu).to include("Carteira", "Metas")
    get root_path
    expect(response).to redirect_to(portfolio_path)
  end

  it "has a page with what doesn't fit in the bar of a phone" do
    get menu_path

    expect(page.css("main li a").pluck("href")).to eq([payables_path, categories_path, bank_accesses_path, accuracy_path])
    get categories_path
    expect(page.css("nav[aria-label=Principal] [aria-current]").map { it.text.squish }).to eq(%w[Categorias Mais])
  end

  it "says in the menu how many entries wait" do
    create_list(:entry, 2)
    get budget_path
    expect(menu).to include("Revisar 2")

    allow(Entry).to receive(:to_review).and_return(instance_double(ActiveRecord::Relation, count: 100))
    get budget_path
    expect(menu).to include("Revisar 99+")
  end

  it "keeps the menu of the last one in what serves both" do
    get budget_path
    get new_backup_path

    expect(menu).to include("Orçamento")
    expect(page.at_css("[aria-label='Áreas do app'] [aria-current]").text).to eq("Dia a dia")
  end
end
