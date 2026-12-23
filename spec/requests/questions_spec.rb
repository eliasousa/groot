# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Questions" do
  let(:portfolio) { Portfolio.current }

  it "lists the questions of each questionnaire" do
    portfolio.questions.where(questionnaire: "real_estate").destroy_all

    get questions_path

    expect(page.css("main h2").map(&:text)).to eq(["Ações nacionais e internacionais", "Fundos imobiliários e REITs"])
    expect(page.css("main li").size).to eq(11)
  end

  it "adds one" do
    get new_question_path(questionnaire: "real_estate")
    expect(page.at_css("main").text).to include("Fundos imobiliários e REITs")

    post questions_path, params: { question: { questionnaire: "real_estate", criterion: "Gestão", text: "A gestão é boa?" } }

    expect(response).to redirect_to(questions_path)
    expect(portfolio.questions.last).to have_attributes(questionnaire: "real_estate", criterion: "Gestão", default_number: nil)
  end

  it "points out what is missing" do
    post questions_path, params: { question: { questionnaire: "stocks", criterion: "", text: "" } }

    expect(response).to have_http_status(:unprocessable_content)
    expect(page.text).to include("Informe o critério em poucas palavras.", "Escreva a pergunta.")
  end

  describe "an existing one" do
    let(:question) { portfolio.questions.first }

    it "is changed, but not moved to the other questionnaire" do
      get edit_question_path(question)
      expect(page.at_css("h1").text).to eq("ROE")

      patch question_path(question), params: { question: { criterion: "Retorno", questionnaire: "real_estate" } }

      expect(response).to redirect_to(questions_path)
      expect(question.reload).to have_attributes(criterion: "Retorno", questionnaire: "stocks")
    end

    it "isn't left blank" do
      patch question_path(question), params: { question: { text: " " } }

      expect(response).to have_http_status(:unprocessable_content)
    end

    it "is deleted" do
      delete question_path(question)

      expect(response).to redirect_to(questions_path)
      expect(portfolio.questions.count).to eq(16)
    end

    it "comes back with the default ones" do
      question.destroy!

      post default_questions_path

      expect(flash[:notice]).to eq("As perguntas padrão estão de volta.")
      expect(portfolio.questions.count).to eq(17)
    end
  end
end
