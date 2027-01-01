# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Dia a dia without a bank" do
  before { travel_to Time.zone.local(2026, 12, 20, 12) }

  it "goes by what is typed and by the statements of the bank" do
    visit overview_path
    click_link "Lançar à mão"
    fill_in "Nome", with: "Conta Um"
    click_button "Salvar"

    fill_in "Valor", with: "32,50"
    fill_in "Descrição", with: "Feira"
    fill_in "Data", with: Date.new(2026, 12, 18)
    select "Prazeres", from: "Categoria"
    click_button "Salvar"
    expect(page).to have_css("li", text: /Feira.*R\$ 32,50.*Prazeres/m)

    click_link "Editar Feira"
    fill_in "Valor", with: "35"
    click_button "Salvar"
    expect(page).to have_css("li", text: /Feira.*R\$ 35,00/m)

    file = Tempfile.new(["extrato", ".ofx"])
    file.write(ofx(ofx_transaction("1", "FEIRA LIVRE", "-35.00", "2026-12-18"), ofx_transaction("2", "LOJA AZUL", "-80.00", "2026-12-19")))
    file.close
    click_link "Importar extrato"
    attach_file "Arquivo OFX", file.path
    click_button "Importar"

    expect(page).to have_text("1 lançamento novo em Conta Um.")
    expect(page).to have_css("h2", text: "Novo 1")
    expect(page).to have_text("LOJA AZUL")
    expect(page).to have_no_text("FEIRA LIVRE")
  end

  it "writes by itself what repeats every month and what is in installments" do
    account = create(:account, name: "Conta Um")
    visit new_entry_path
    fill_in "Valor", with: "1.500"
    fill_in "Descrição", with: "Aluguel"
    fill_in "Data", with: Date.new(2026, 12, 5)
    select "Custos Fixos", from: "Categoria"
    choose "Todo mês"
    expect(page).to have_text("Entra sozinho todo mês neste dia, até você parar.")
    click_button "Salvar"
    expect(page).to have_css("li", text: /Aluguel.*todo mês/m)

    click_link "Lançar"
    fill_in "Valor", with: "100"
    fill_in "Descrição", with: "Geladeira"
    fill_in "Data", with: Date.new(2026, 12, 10)
    select "Conforto", from: "Categoria"
    expect(page).to have_no_field("Total de parcelas")
    choose "Em parcelas"
    fill_in "Total de parcelas", with: "10"
    click_button "Salvar"
    expect(page).to have_css("li", text: /Geladeira.*parcela 1\/10/m)

    travel_to Time.zone.local(2027, 1, 12, 12)
    visit entries_path
    expect(page).to have_css("li", text: /Geladeira.*parcela 2\/10/m)
    expect(page).to have_css("li", text: /Aluguel.*todo mês/m)

    click_link "Editar Aluguel"
    choose "Não"
    click_button "Salvar"
    expect(page).to have_no_text("todo mês")
    expect(account.entries.count).to eq(4)
  end
end
