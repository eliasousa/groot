# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Keeping the portfolio" do
  it "adds, corrects, pauses and removes holdings" do
    visit root_path
    click_link "Adicionar ativo"
    click_link "Ações internacionais"
    fill_in "Ticker", with: "tech"
    fill_in "Quantidade", with: "5"
    fill_in "Preço", with: "200"
    click_button "Salvar"

    expect(page).to have_text("TECH adicionado à carteira.")
    expect(page).to have_text("Falta o dólar")

    fill_in "Dólar", with: "5,40"
    fill_in "Quantidade de TECH", with: "10"
    click_button "Salvar"

    expect(page).to have_text("Carteira atualizada.")
    expect(page).to have_css("dd", text: "R$ 10.800,00")
    expect(page).to have_no_text("Alterações não salvas")

    click_link "Editar TECH"
    check "Pausar aportes"
    click_button "Salvar"

    expect(page).to have_text("Aportes pausados")

    click_link "Editar TECH"
    accept_confirm("Remover TECH da carteira?") { click_button "Remover da carteira" }

    expect(page).to have_text("Sua carteira está vazia")
  end

  describe "with changes not saved" do
    before do
      create(:holding, portfolio: Portfolio.current, name: "ACAO3", quantity: "100")
      visit root_path
      fill_in "Quantidade de ACAO3", with: "150"
    end

    it "asks before leaving the page" do
      dismiss_confirm("Sair sem salvar as alterações?") { click_link "Editar ACAO3" }

      expect(page).to have_field("Quantidade de ACAO3", with: "150")
      expect(page).to have_text("Alterações não salvas")
    end

    it "discards them without asking" do
      click_link "Descartar"

      expect(page).to have_field("Quantidade de ACAO3", with: "100")
      expect(page).to have_no_text("Alterações não salvas")
    end

    it "keeps them to be fixed when one is refused" do
      fill_in "Quantidade de ACAO3", with: "muitas"
      click_button "Salvar"

      expect(page).to have_text("Nada foi salvo. Corrija os campos destacados.")
      expect(page).to have_text("Alterações não salvas")
      expect(page).to have_field("Quantidade de ACAO3", with: "muitas", focused: true)
    end
  end
end
