# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Bills to pay" do
  it "are remembered in the review until they are paid" do
    due = 3.days.from_now.to_date
    visit review_path
    click_link "Ver todas as contas a pagar"
    click_link "Adicionar conta"
    fill_in "Nome", with: "Aulas de violão"
    fill_in "Valor aproximado", with: "850"
    fill_in "Dia do vencimento", with: due.day
    fill_in "Como aparece no banco (opcional)", with: "Carlos"
    click_button "Salvar"
    expect(page).to have_text("Aulas de violão adicionada.")

    click_link "Revisar"
    expect(page).to have_text("Vence em #{I18n.l(due, format: :short_day)}")
    click_button "Já paguei Aulas de violão"
    expect(page).to have_no_text("Vence em")

    click_link "Ver todas as contas a pagar"
    click_button "Desfazer o pagamento de Aulas de violão"
    expect(page).to have_button("Já paguei Aulas de violão")
    expect(page).to have_no_text("foi marcada como paga")
  end
end
