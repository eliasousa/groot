# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Restoring a backup" do
  it "asks first, and then takes the place of everything" do
    saved = create(:holding, :fixed_income, portfolio: Portfolio.current, name: "Guardado")
    file = Tempfile.create(["groot", ".json.gz"], binmode: true)
    file.write(Portfolio.backup)
    file.close
    saved.update!(name: "Depois")

    visit root_path
    expect(page).to have_link("Baixar backup", href: backup_path)
    click_link "Restaurar backup"
    attach_file "Arquivo de backup", file.path
    accept_confirm(/Substituir tudo/) { click_button "Restaurar" }

    expect(page).to have_text("Backup restaurado.")
    expect(page).to have_link("Editar Guardado")
    expect(page).to have_no_link("Editar Depois")
  ensure
    File.delete(file)
  end
end
