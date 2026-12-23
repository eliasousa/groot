# frozen_string_literal: true

require "rails_helper"

RSpec.describe Portfolio::Import do
  let(:portfolio) { create(:portfolio) }

  def import(*holdings)
    portfolio.import({ holdings: }.to_json)
  end

  def stock(**fields)
    { asset_class: "national_stocks", name: "WEGE3", quantity: 100, price: 40.15 }.merge(fields)
  end

  def bond(**fields)
    { asset_class: "fixed_income", name: "CDB 110%", institution: "Banco A", amount: 12_000.5 }.merge(fields)
  end

  it "adds what isn't in the portfolio, only when told to save" do
    import = import(stock, bond)

    expect(import.errors).to be_empty
    expect(Holding.count).to eq(0)

    import.save!

    portfolio.reload
    expect(portfolio.holdings.find_by!(name: "WEGE3")).to have_attributes(quantity: 100, price: BigDecimal("40.15"))
    expect(portfolio.holdings.find_by!(name: "CDB 110%")).to have_attributes(institution: "Banco A", amount: BigDecimal("12000.5"))
  end

  it "updates only the fields given and leaves alone what isn't mentioned" do
    updated = create(:holding, portfolio:, name: "WEGE3", quantity: "10", price: "40", paused: true)
    other = create(:holding, portfolio:, name: "ITUB4", quantity: "7")

    import(stock(name: " wege3 ").except(:price)).save!

    expect(updated.reload).to have_attributes(quantity: 100, price: 40, paused: true)
    expect(other.reload.quantity).to eq(7)
  end

  it "tells apart what is new, changed, the same and not mentioned" do
    changed = create(:holding, portfolio:, name: "WEGE3")
    unchanged = create(:holding, portfolio:, name: "ITUB4", quantity: "7", price: "30")
    not_mentioned = create(:holding, portfolio:, name: "PETR4")
    import = import(stock, stock(name: "ITUB4", quantity: 7, price: 30.0), stock(name: "VALE3"))

    statuses = import.portfolio.holdings.to_h { [it.name, import.status_of(it)] }

    expect(statuses).to eq(
      changed.name => :changed, unchanged.name => :unchanged, not_mentioned.name => :not_mentioned, "VALE3" => :added
    )
  end

  it "keeps the same fixed income at two institutions apart" do
    import(bond, bond(institution: "Banco B", amount: 10)).save!

    expect(portfolio.reload.holdings.map(&:institution)).to contain_exactly("Banco A", "Banco B")
  end

  it "reads 1.234 as a little over one, and keeps every decimal" do
    import(stock(quantity: 1.234), stock(name: "VALE3", quantity: 0.00000001)).save!

    expect(portfolio.reload.holdings.pluck(:quantity)).to contain_exactly(BigDecimal("1.234"), BigDecimal("0.00000001"))
  end

  {
    "an unknown class" => [{ asset_class: "gold" }, /\AWEGE3: classe desconhecida.+national_stocks/],
    "a field its class doesn't have" => [{ amount: 10 }, "WEGE3: campo desconhecido. Esta classe aceita: asset_class, name, quantity, price."],
    "a number written as text" => [{ quantity: "1.234" }, "WEGE3: quantity, price e amount precisam ser números do JSON, sem aspas."],
    "a negative number" => [{ quantity: -5 }, "WEGE3: Quantidade informe um número com até 8 casas decimais, ex.: 1.200,50."],
    "more decimals than fit" => [{ price: 1.123456789 }, "WEGE3: Preço informe um número com até 8 casas decimais, ex.: 1.200,50."],
    "a price of zero" => [{ price: 0 }, "WEGE3: Preço informe um valor maior que zero ou deixe em branco."]
  }.each do |problem, (fields, message)|
    it "refuses #{problem}" do
      expect(import(stock(**fields)).errors).to contain_exactly(message)
    end
  end

  it "refuses the same holding twice" do
    expect(import(stock, stock(name: "wege3", quantity: 5)).errors).to eq(["wege3: aparece mais de uma vez. Junte em um item só."])
  end

  it "refuses a new holding without the number that says how much of it there is" do
    expect(import(stock.except(:quantity), bond.except(:amount)).errors).to eq(
      ["WEGE3: é novo na carteira e precisa de quantity.", "CDB 110%: é novo na carteira e precisa de amount."]
    )
  end

  it "saves nothing when any value is invalid" do
    expect { import(stock, stock(name: "VALE3", quantity: -1)).save! }.to raise_error(ActiveRecord::RecordInvalid)
    expect(Holding.count).to eq(0)
  end
end
