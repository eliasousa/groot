# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Importing a backup of the prototype" do
  it "asks first, and then takes the place of the portfolio" do
    create(:holding, :fixed_income, portfolio: Portfolio.current, name: "Velho")
    file = Tempfile.create(["diagrama", ".json"])
    file.write({ v: 1, metas: { rf: 100 }, perguntas: [], ativos: [{ id: "x1", classe: "rf", nome: "Novo", valor: 10 }] }.to_json)
    file.close

    visit root_path
    click_link "Importar backup do protótipo"
    attach_file "Arquivo .json", file.path
    accept_confirm(/substitui tudo/) { click_button "Importar" }

    expect(page).to have_text("Backup importado.")
    expect(page).to have_link("Editar Novo")
    expect(page).to have_no_link("Editar Velho")
  ensure
    File.delete(file)
  end
end
