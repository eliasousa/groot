# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Goals" do
  let(:portfolio) { Portfolio.current }

  it "shows each goal beside what the class is today" do
    create(:holding, :fixed_income, portfolio:)

    get goals_path

    fields = page.css("main form .space-y-1\\.5").to_h { [it.at_css("label").text, it.at_css("p").text] }
    expect(fields).to include("Renda fixa" => "Hoje: 100,0%", "REITs" => "Hoje: 0,0%")
    expect(page.at_css("[role=status]").text).to eq("Soma: 0%. Faltam 100 pontos para fechar 100%.")
  end

  it "saves goals that add up to 100%" do
    patch goals_path, params: { portfolio: { national_stocks_goal: "40", fixed_income_goal: "60" } }

    expect(response).to redirect_to(portfolio_path)
    expect(flash[:notice]).to eq("Metas atualizadas.")
    expect(portfolio.reload).to have_attributes(national_stocks_goal: 40, fixed_income_goal: 60, goals_set?: true)
  end

  it "refuses goals that don't, and says by how much" do
    patch goals_path, params: { portfolio: { national_stocks_goal: "50", fixed_income_goal: "60" } }

    expect(response).to have_http_status(:unprocessable_content)
    expect(page.at_css("[role=status]").text).to eq("Soma: 110%. Sobram 10 pontos para fechar 100%.")
    expect(portfolio.reload.goals_total).to eq(0)
  end

  it "refuses a goal that isn't a whole number" do
    patch goals_path, params: { portfolio: { national_stocks_goal: "12,5", fixed_income_goal: "88" } }

    expect(response).to have_http_status(:unprocessable_content)
    expect(page.at_css("#portfolio_national_stocks_goal")["aria-invalid"]).to eq("true")
  end
end
