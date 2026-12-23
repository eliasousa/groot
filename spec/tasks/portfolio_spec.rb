# frozen_string_literal: true

require "rails_helper"
require "rake"

RSpec.describe "portfolio tasks" do # rubocop:disable RSpec/DescribeClass
  let(:portfolio) { create(:portfolio) }
  let(:file) { Tempfile.create("portfolio") }

  before do
    Rails.application.load_tasks unless Rake::Task.task_defined?("portfolio:preview")
    %w[portfolio:preview portfolio:import portfolio:update_prices].each { Rake::Task[it].reenable }
    create(:holding, portfolio:, name: "WEGE3", quantity: "10", price: nil)
    create(:holding, :international, portfolio:, name: "TECH", quantity: "5", price: "200")
  end

  after { File.delete(file) }

  def run(task, *holdings)
    file.write({ holdings: }.to_json)
    file.flush
    stub_const("ENV", ENV.to_h.merge("FILE" => file.path))
    Rake::Task[task].invoke
  end

  it "shows what would change and saves nothing" do
    text = <<~TEXT
      Ações nacionais: R$ 1.200,00
        alterado    WEGE3 · 30 × R$ 40,00 = R$ 1.200,00 · antes: quantidade 10, preço –
        novo        ITUB4 · 7 · Falta o preço

      Ações internacionais: R$ 5.400,00
        não citado  TECH · 5 × US$ 200,00 = R$ 5.400,00

      Renda fixa: R$ 100,50
        novo        CDB · Banco A · R$ 100,50

      Total: R$ 6.700,50
      Dólar: R$ 5,40
    TEXT

    expect do
      run("portfolio:preview",
          { asset_class: "national_stocks", name: "WEGE3", quantity: 30, price: 40 },
          { asset_class: "national_stocks", name: "ITUB4", quantity: 7 },
          { asset_class: "fixed_income", name: "CDB", institution: "Banco A", amount: 100.5 })
    end.to output(satisfy { it.tr("\u00A0", " ") == text }).to_stdout
    expect(portfolio.reload.holdings.pluck(:name, :quantity)).to contain_exactly(["WEGE3", 10], ["TECH", 5])
  end

  it "saves it" do
    portfolio.update!(dollar_rate: nil)

    expect { run("portfolio:import", { asset_class: "national_stocks", name: "WEGE3", quantity: 30 }) }.
      to output(/alterado.+Carteira gravada\./m).to_stdout
    expect(portfolio.reload.holdings.find_by!(name: "WEGE3").quantity).to eq(30)
  end

  it "updates the prices and tells which tickers weren't found" do
    stub_quotes("BRL=X" => 5.5, "TECH" => 210)

    expect { Rake::Task["portfolio:update_prices"].invoke }.
      to output("Preços atualizados.\nWEGE3: Ticker não encontrado. Confira se está certo ou informe um preço manual.\n").to_stdout
    expect(portfolio.reload.holdings.find_by!(name: "TECH").price).to eq(210)
  end

  it "fails when the prices couldn't be updated" do
    stub_quotes_unavailable

    expect { Rake::Task["portfolio:update_prices"].invoke }.
      to raise_error(SystemExit).and output(/Não foi possível buscar os preços/).to_stderr
  end

  it "stops at an invalid value, before saving" do
    expect { run("portfolio:import", { asset_class: "national_stocks", name: "WEGE3", quantity: -1 }) }.
      to raise_error(SystemExit).and output(/WEGE3: Quantidade informe um número/).to_stderr
    expect(portfolio.reload.holdings.find_by!(name: "WEGE3").quantity).to eq(10)
  end
end
