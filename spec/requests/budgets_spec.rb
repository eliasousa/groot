# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Budget" do
  before do
    travel_to Time.zone.local(2026, 12, 20, 12)
    Category.start
  end

  def confirm(cents, category, on = Date.current)
    create(:entry, :confirmed, amount_cents: cents, category:, occurred_on: on)
  end

  def named(name) = Category.find_by!(name:)

  def lines = page.css("main ul li").to_h { [it.at_css("span.font-semibold").text.strip, it.text.squish] }

  it "asks for the salary before anything" do
    get budget_path

    expect(page.text).to include("Nenhum salário confirmado ainda.")
    expect(lines["Metas"]).to include("24% do salário", "Disponível R$ 0,00")
  end

  it "shows what each category has, spent and still has, and what is missing" do
    confirm(1_000_00, Category.salary)
    confirm(-250_00, named("Metas"))
    confirm(-50_00, named("Conforto"))
    confirm(-5_00, create(:category, name: "Presentes"))
    create(:entry, amount_cents: -30_00)
    create(:entry, amount_cents: 7_00)

    get budget_path

    expect(lines["Metas"]).to include("Passou R$ 10,00", "Gasto R$ 250,00")
    expect(lines["Conforto"]).to include("Disponível R$ 150,00", "Gasto R$ 50,00", "de R$ 200,00")
    expect(page.at_css("a[href='#{entries_path(month: "2026-12", category: named("Conforto").id)}']")).to be_present
    expect(page.at_css("[aria-labelledby=others]").text.squish).to include("Presentes R$ 5,00")
    expect(page.text.squish).to include("Falta revisar 2 lançamentos. Saídas: R$ 30,00", "Entradas: R$ 7,00", "Salário do mês: R$ 1.000,00")
    expect(page.at_css("[aria-label='Mês seguinte']")).to be_nil
    expect(page.at_css("main dl").parent.text.squish).to include("Disponível R$ 695,00", "Hoje", "Gasto R$ 305,00", "Receita R$ 1.000,00")

    confirm(-1_000_00, named("Conforto"))
    get budget_path
    expect(page.at_css("main dl").parent.text.squish).to include("Passou R$ 305,00")
  end

  it "says that the salary is from another month" do
    confirm(1_000_00, Category.salary, Date.new(2026, 11, 5))

    get budget_path
    expect(page.text.squish).to include("Provisório O salário deste mês ainda não entrou. Valem os valores de novembro de 2026: R$ 1.000,00")

    get budget_path(month: "2026-11")
    expect(page.text.squish).to include("Novembro de 2026", "Salário do mês: R$ 1.000,00")
    expect(page.at_css("[aria-label='Mês seguinte']")["href"]).to eq(budget_path(month: "2026-12"))
  end

  it "adjusts the amounts of a month" do
    confirm(1_000_00, Category.salary)
    get edit_budget_path(month: "2026-12")
    expect(page.at_css("#amount_#{named("Prazeres").id}-hint").text.squish).to include("5% do salário: R$ 50,00")

    patch budget_path(month: "2026-12"), params: { budget: { amounts: { named("Prazeres").id => "0", named("Metas").id => "" } } }
    expect(response).to redirect_to(budget_path(month: "2026-12"))
    confirm(-1_00, named("Prazeres"))
    get budget_path
    expect(lines["Prazeres"]).to include("ajustado", "Passou R$ 1,00")

    patch budget_path(month: "2026-12"), params: { budget: { amounts: { named("Metas").id => "muito" } } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(page.at_css("#amount_#{named("Metas").id}").to_h).to include("value" => "muito", "aria-invalid" => "true")
  end

  it "changes the percentages, only if they add up" do
    get edit_budget_plan_path
    expect(page.css("main label").map(&:text)).to start_with("Liberdade Financeira", "Metas")

    patch budget_plan_path, params: { budget_plan: { percents: { named("Metas").id => "90" } } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(page.at_css("[role=status]").text).to eq("Soma: 90%. Faltam 10 pontos para fechar 100%.")

    patch budget_plan_path, params: { budget_plan: { percents: { named("Metas").id => "90", named("Conforto").id => "10" } } }
    expect(response).to redirect_to(budget_path)
    expect(BudgetPlan.current.percent_of(named("Metas"))).to eq(90)
  end
end
