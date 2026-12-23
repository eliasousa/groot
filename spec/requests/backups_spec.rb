# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Backups" do
  def upload(content)
    Rack::Test::UploadedFile.new(StringIO.new(content), "application/json", original_filename: "diagrama.json")
  end

  it "imports the file and shows the portfolio" do
    get new_backup_path
    expect(page.at_css("form")["data-turbo-confirm"]).to start_with("Importar substitui tudo")

    file = { v: 1, metas: {}, perguntas: [], ativos: [{ id: "x1", classe: "cripto", nome: "btc", qtd: 1 }] }.to_json
    post backup_path, params: { file: upload(file) }

    expect(response).to redirect_to(root_path)
    expect(flash[:notice]).to eq("Backup importado.")
    expect(Portfolio.current.holdings.sole.name).to eq("BTC")
  end

  it "refuses what isn't a backup, or no file at all" do
    [{ file: upload("{}") }, { file: "texto" }, {}].each do |params|
      post(backup_path, params:)

      expect(response).to have_http_status(:unprocessable_content)
      expect(page.at_css("[role=alert]").text).to include("Nada foi alterado.")
    end
  end
end
