# frozen_string_literal: true

require "rails_helper"

RSpec.describe Portfolio::Backup do
  let(:portfolio) { create_worked_example(Portfolio.current) }

  # Every row of every table, as the database has it.
  def everything
    described_class::MODELS.to_h { [it.table_name, it.lease_connection.select_all("SELECT * FROM #{it.table_name}").to_a] }
  end

  def content(backup) = JSON.parse(backup)

  before do
    portfolio.contributions.build(amount: "5.000").tap(&:suggest).record
    portfolio.holdings.find_by!(name: "SHOP11").destroy!
    portfolio.holdings.find_by!(name: "BTC").update!(manual_price: "500.000,12345678", paused: true)
    Pluggy::Sample.load
    Budget.new(Date.current).adjust(Category.named("Metas").id => "100")
    create(:payable).settlements.create!(month: Date.current.beginning_of_month)
    portfolio.questions.create!(questionnaire: "stocks", criterion: "Cultura", text: "É um lugar “bom” de se trabalhar?")
  end

  it "puts everything back exactly as it was, in place of what is there" do
    before = everything
    backup = Portfolio.backup

    portfolio.holdings.find_by!(name: "ACAO3").update!(quantity: 1, name: "OUTRA3")
    portfolio.contributions.last.undo
    portfolio.restore_default_questions
    portfolio.update!(national_stocks_goal: 0, fixed_income_goal: 55)

    expect(Portfolio.restore(backup)).to be(true)
    expect(everything).to eq(before)
    expect(before.values.map(&:size)).to all(be_positive)
  end

  it "fills an app that was just installed" do
    before = everything
    backup = Portfolio.backup
    described_class::MODELS.reverse_each(&:delete_all)

    expect(Portfolio.restore(backup)).to be(true)
    expect(everything).to eq(before)
  end

  it "takes a gzipped one, as the first ones were" do
    expect(Portfolio.restore(Zlib.gzip(Portfolio.backup))).to be(true)
  end

  it "takes one from an older version, without what is newer and with what is gone" do
    old = content(Portfolio.backup)
    old["version"] -= 1
    old["tables"].delete("purchases")
    old["tables"]["contributions"].each { it["mode"] = "auvp" }
    old["tables"]["holdings"].each { it.delete("paused") }

    expect(Portfolio.restore(old.to_json)).to be(true)
    expect(Purchase.count).to eq(0)
    expect(Contribution.count).to eq(1)
    expect(Holding.where(paused: true)).to be_empty
  end

  it "leaves the everyday part alone when the file is from before it" do
    old = content(Portfolio.backup)
    described_class::EVERYDAY.each { |model| old["tables"].delete(model.table_name) }

    expect { expect(Portfolio.restore(old.to_json)).to be(true) }.not_to change { everything.values.last(described_class::EVERYDAY.size) }
  end

  it "never has the bank credentials, and keeps the ones this machine has" do
    access = create(:bank_access, name: "Ana", client_secret: "segredo")
    backup = Portfolio.backup
    expect(backup).not_to include(access.client_id)
    expect(content(backup)["tables"]["bank_accesses"].last.keys).not_to include("client_id", "client_secret")

    expect(Portfolio.restore(backup)).to be(true)
    expect(BankAccess.find(access.id)).to have_attributes(client_id: access.client_id, client_secret: "segredo")

    access.update!(name: "Bia")
    expect(Portfolio.restore(backup)).to be(true)
    expect(BankAccess.find(access.id)).to have_attributes(client_id: nil, ready?: false)
  end

  describe "a file that isn't a good backup" do
    def changed = content(Portfolio.backup).tap { yield it, it["tables"] }.to_json

    it "changes nothing" do
      backup = Portfolio.backup
      files = {
        "empty" => "", "text" => "não é um backup", "image" => "\x89PNG\r\n\xFF\x00".b, "other JSON" => "[]",
        "another app's" => { app: "outro", version: 1, tables: {} }.to_json,
        "cut short" => backup[0, backup.size / 2],
        "gzipped and cut short" => Zlib.gzip(backup)[0, 500],
        "from a newer version" => changed { |file, _| file["version"] += 1 },
        "with no portfolio" => changed { |_, tables| tables.each_value(&:clear) },
        "with rows that aren't rows" => changed { |_, tables| tables["holdings"] = ["ACAO3"] },
        "with an unknown class" => changed { |_, tables| tables["holdings"].first["asset_class_key"] = "ouro" },
        "with an answer to nothing" => changed { |_, tables| tables["questions"].shift },
        "with a holding without a name" => changed { |_, tables| tables["holdings"].first["name"] = nil }
      }
      before = everything

      files.each { |name, file| expect(Portfolio.restore(file)).to be(false), "the #{name} one was taken" }
      expect(everything).to eq(before)
    end
  end
end
