# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Setting goals and scores" do
  it "tells what to buy" do
    stub_quotes("BRL=X" => 5, "ACAO3.SA" => 40)
    portfolio = Portfolio.current
    create(:holding, portfolio:, name: "ACAO3", quantity: "10", price: "40")
    create(:holding, :fixed_income, portfolio:, name: "Tesouro", amount: "1.600", typed_score: 10)

    visit portfolio_path
    click_link "Definir metas"
    find_field("Ajustar Ações nacionais").set("30")
    expect(page).to have_field("Ações nacionais", with: "30")
    expect(page).to have_text("Soma: 30%. Faltam 70 pontos para fechar 100%.")
    fill_in "Renda fixa", with: "70", exact: true
    expect(page).to have_field("Ajustar Renda fixa", with: "70")
    expect(page).to have_text("Soma: 100%")
    click_button "Salvar"

    expect(page).to have_text("Metas atualizadas.")
    click_link "Editar ACAO3"
    within("fieldset", text: "ROE") { find("label", text: "Sim").click }
    within("fieldset", text: "Crescimento") { find("label", text: "Não").click }
    within("fieldset", text: "Dividendos") { find("label", text: "Sim").click }
    expect(page).to have_css("h2", text: "Nota: 1")
    expect(page).to have_text("8 sem resposta")
    click_button "Salvar"

    expect(page).to have_css("li", text: /ACAO3.*Nota 1 · 8 sem resposta.*Comprar/m)
    expect(page).to have_css("li", text: /Tesouro.*Nota 10.*Aguardar/m)

    click_link "Editar ACAO3"
    fill_in "Nota digitada (opcional)", with: "7"
    expect(page).to have_no_text("8 sem resposta")
    click_button "Salvar"

    expect(page).to have_css("li", text: /ACAO3.*Nota 7(?! ·)/m)
    click_link "Editar ACAO3"
    expect(page).to have_no_css("fieldset")
    fill_in "Nota digitada (opcional)", with: ""
    expect(page).to have_css("fieldset", count: 11)

    click_link "Perguntas"
    click_link "Adicionar pergunta em Ações nacionais e internacionais"
    fill_in "Critério", with: "Cultura"
    fill_in "Pergunta", with: "As pessoas gostam de trabalhar lá?"
    click_button "Salvar"

    expect(page).to have_text("Pergunta adicionada.")
    click_link "Cultura"
    accept_confirm { click_button "Excluir pergunta" }
    expect(page).to have_text("Pergunta excluída.")
    accept_confirm { click_button "Voltar às perguntas padrão" }
    expect(page).to have_text("As perguntas padrão estão de volta.")
  end
end
