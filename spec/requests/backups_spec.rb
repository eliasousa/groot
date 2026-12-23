# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Backups" do
  def upload(content)
    Rack::Test::UploadedFile.new(StringIO.new(content), "application/gzip", true, original_filename: "groot.json.gz")
  end

  it "downloads everything and puts it back" do
    create(:holding, portfolio: Portfolio.current, name: "ACAO3")

    get backup_path
    expect(response.media_type).to eq("application/gzip")
    expect(response.headers["Content-Disposition"]).to include("attachment", "groot-#{Date.current}.json.gz")
    file = response.body

    Holding.sole.update!(name: "OUTRA3")
    get new_backup_path
    expect(page.at_css("main form")["data-turbo-confirm"]).to start_with("Substituir tudo")
    post backup_path, params: { file: upload(file) }

    expect(response).to redirect_to(root_path)
    expect(flash[:notice]).to eq("Backup restaurado.")
    expect(Holding.sole.name).to eq("ACAO3")
  end

  it "refuses what isn't a backup, or no file at all" do
    [{ file: upload("{}") }, { file: "texto" }, {}].each do |params|
      post(backup_path, params:)

      expect(response).to have_http_status(:unprocessable_content)
      expect(page.at_css("[role=alert]").text).to include("Nada foi alterado.")
    end
  end
end
