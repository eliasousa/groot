# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Areas" do
  def menu = page.css("nav[aria-label=Principal] a").map(&:text)

  it "opens in investments, and then in the last one used" do
    get root_path
    expect(response).to redirect_to(portfolio_path)

    get review_path
    expect(menu).to eq(%w[Revisar Orçamento Lançamentos Categorias Conexões])
    get root_path
    expect(response).to redirect_to(review_path)

    get goals_path
    expect(menu).to include("Carteira", "Metas")
    get root_path
    expect(response).to redirect_to(portfolio_path)
  end

  it "keeps the menu of the last one in what serves both" do
    get budget_path
    get new_backup_path

    expect(menu).to include("Orçamento")
    expect(page.at_css("[aria-label='Áreas do app'] [aria-current]").text).to eq("Dia a dia")
  end
end
