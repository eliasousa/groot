# frozen_string_literal: true

require "rails_helper"

RSpec.describe Entry::Guesser do
  let(:books) { create(:category, name: "Livros") }
  let(:url) { %r{\Ahttps://api\.anthropic\.com/v1/messages} }
  let!(:entry) { create(:entry, description: "LIVRARIA NOVA 123.456-7", amount_cents: -39_90, account: create(:account, name: "Conta Secreta", last4: "9876")) }

  before { stub_const("ENV", ENV.to_h.merge("ANTHROPIC_API_KEY" => "chave")) }

  def answer(text, stop_reason: "end_turn")
    body = {
      id: "msg_1", type: "message", role: "assistant", model: "claude-opus-5-6", stop_reason:, stop_sequence: nil,
      content: [{ type: "text", text: }], usage: { input_tokens: 1, output_tokens: 1 }
    }
    stub_request(:post, url).to_return(headers: { "Content-Type" => "application/json" }, body: body.to_json)
  end

  it "guesses from the owner's categories, and never confirms by itself" do
    create(:entry, :confirmed, description: "SEBO DA ANA", category: books)
    create(:entry, description: "XPTO")
    answer({ answers: [{ id: 0, category: "nenhuma" }, { id: 1, category: "Livros" }] }.to_json)

    Entry.guess_new

    expect(entry.reload).to have_attributes(guessed_category: books, confirmed?: false)
    expect(Entry.find_by!(description: "XPTO")).to have_attributes(guessed_category: nil, guessed_at: be_present)
    Entry.guess_new
    expect(WebMock).to have_requested(:post, url).once
  end

  it "tells it only descriptions, amounts, categories and examples" do
    create(:entry, :confirmed, description: "SEBO DA ANA", category: books)
    answer({ answers: [] }.to_json)
    Entry.guess_new

    expect(WebMock).to(have_requested(:post, url).with do |request|
      body = JSON.parse(request.body)
      question = JSON.parse(body["messages"][0]["content"])
      expect(body).to include("model" => "claude-opus-5-6", "fallbacks" => "default")
      expect(body["output_config"]["format"]["schema"].dig("properties", "answers", "items", "properties", "category", "enum")).to include("Livros", "nenhuma")
      expect(question["lancamentos"]).to eq([{ "id" => 0, "descricao" => "LIVRARIA NOVA", "valor" => -39.9 }])
      expect(question["exemplos"]).to eq([{ "descricao" => "SEBO DA ANA", "valor" => -10.0, "categoria" => "Livros" }])
      expect(request.body).not_to match(/Secreta|9876|123/)
    end)
  end

  it "leaves them for the next time when there is no answer" do
    answer("{", stop_reason: "max_tokens")
    Entry.guess_new
    answer("{")
    Entry.guess_new
    stub_request(:post, url).to_return(status: 400, body: "{}")
    Entry.guess_new

    expect(entry.reload.guessed_at).to be_nil
  end

  it "guesses after the banks bring something" do
    answer({ answers: [{ id: 0, category: "Livros" }] }.to_json)
    books

    GuessCategoriesJob.perform_now

    expect(entry.reload.guessed_category).to eq(books)
  end

  it "asks nothing without a key" do
    stub_const("ENV", ENV.to_h.except("ANTHROPIC_API_KEY"))

    RefreshBanksJob.perform_now
    expect(WebMock).not_to have_requested(:post, url)
  end
end
