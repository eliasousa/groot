# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Keeping the portfolio" do
  it "adds, prices, corrects, pauses and removes holdings" do
    stub_quotes("BRL=X" => 5.4, "TECH" => 200)

    visit portfolio_path
    click_link "Adicionar ativo"
    click_link "Ações internacionais"
    fill_in "Ticker", with: "tech"
    fill_in "Quantidade", with: "5"
    click_button "Salvar"

    expect(page).to have_text("TECH adicionado à carteira.")
    expect(page).to have_css("dd", text: "R$ 5.400,00")
    expect(page).to have_text("US$ 200,00")

    fill_in "Quantidade de TECH", with: "10"
    click_button "Salvar"

    expect(page).to have_text("Carteira atualizada.")
    expect(page).to have_css("dd", text: "R$ 10.800,00")
    expect(page).to have_no_text("Alterações não salvas")

    stub_quotes("BRL=X" => 5.5, "TECH" => 200)
    click_button "Atualizar preços"

    expect(page).to have_text("Preços atualizados.")
    expect(page).to have_css("dd", text: "R$ 11.000,00")

    click_link "Editar TECH"
    check "Pausar aportes"
    fill_in "Preço manual", with: "100"
    click_button "Salvar"

    expect(page).to have_text("Fora: aportes pausados")
    expect(page).to have_css("dd", text: "R$ 5.500,00")

    click_link "Editar TECH"
    accept_confirm("Remover TECH da carteira?") { click_button "Remover da carteira" }

    expect(page).to have_text("Sua carteira está vazia")
  end

  it "leaves alone what is being typed when the new prices arrive" do
    create(:holding, portfolio: Portfolio.current, name: "ACAO3", quantity: "100", price: "40")
    typed = Queue.new
    stub_request(:get, %r{#{Quotes::HOST}/v8/finance/spark}).to_return do
      typed.pop(timeout: 10)
      { body: { "BRL=X" => { close: [5.5] }, "ACAO3.SA" => { close: [41] } }.to_json }
    end

    visit portfolio_path
    expect(page).to have_text("Atualizando os preços…")
    fill_in "Quantidade de ACAO3", with: "150"
    typed << true

    expect(page).to have_no_text("Atualizando os preços…")
    expect(page).to have_field("Quantidade de ACAO3", with: "150")
    click_button "Salvar"
    expect(page).to have_css("dd", text: "R$ 6.150,00")
  end

  it "saves only what was changed, so a page left open doesn't undo what was recorded meanwhile" do
    cdb, = %w[CDB Tesouro].map { create(:holding, :fixed_income, portfolio: Portfolio.current, name: it, amount: "500") }
    visit portfolio_path
    cdb.update!(amount: "700")

    fill_in "Valor atual de Tesouro", with: "1.200"
    click_button "Salvar"

    expect(page).to have_text("Carteira atualizada.")
    expect(page).to have_field("Valor atual de CDB", with: "700,00")
  end

  it "saves the other changes too once the refused one is fixed" do
    %w[CDB Tesouro].each { create(:holding, :fixed_income, portfolio: Portfolio.current, name: it, amount: "500") }
    visit portfolio_path
    fill_in "Valor atual de CDB", with: "700"
    fill_in "Valor atual de Tesouro", with: "muito"
    click_button "Salvar"
    expect(page).to have_text("Nada foi salvo. Corrija os campos destacados.")

    fill_in "Valor atual de Tesouro", with: "1.200"
    click_button "Salvar"
    expect(page).to have_text("Carteira atualizada.")
    expect(Holding.order(:name).pluck(:amount)).to eq([700, 1_200])
  end

  describe "with changes not saved" do
    before do
      create(:holding, portfolio: Portfolio.current, name: "ACAO3", quantity: "100")
      visit portfolio_path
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
