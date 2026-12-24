# frozen_string_literal: true

require "rails_helper"

RSpec.describe Entry::Learning do
  let(:card) { create(:account, :card) }
  let(:categories) { Hash.new { |all, name| all[name] = create(:category, name:) } }

  before { Category.start }

  # Confirmed one after the other, so the last one is the most recent.
  def learn(description, last4, *names, amount_cents: -50_00)
    names.each do |name|
      @clock = (@clock || 90.days.ago) + 1.hour
      create(:entry, :confirmed, account: card, description:, card_last4: last4, amount_cents:, category: categories[name],
                                 learned_at: @clock)
    end
  end

  def entry(description, last4 = nil, **attributes)
    build(:entry, account: card, description:, card_last4: last4, **attributes)
  end

  def propose(...)
    entry = entry(...)
    described_class.new([entry]).proposal_for(entry)
  end

  def proposed(...) = propose(...).then { [it.category&.name, it.group] }

  describe "the example of the requirements" do
    before do
      learn "MERCADO BOM", "1111", "Mercado", "Mercado", "Mercado"
      learn "POSTO SOL", "1111", "Carros"
      learn "UBER TRIP", "1111", "Carros", "Viagens", "Carros"
      learn "FARMACIA VIDA", "1111", "Saúde", "Saúde"
      learn "FARMACIA VIDA", "2222", "Cartões adicionais", "Cartões adicionais"
      learn "LOJA AZUL", "2222", "Cartões adicionais"
      learn "PADARIA REAL", "2222", "Cartões adicionais"
      learn "RESTAURANTE LUA", "2222", "Comida fora"
    end

    it "proposes what the table says" do
      expect(proposed("Mercado Bom #0042", "1111")).to eq(["Mercado", "certain"])
      expect(proposed("POSTO SOL", "1111")).to eq(["Carros", "suggested"])
      expect(proposed("UBER TRIP", "1111")).to eq(["Carros", "suggested"])
      expect(proposed("FARMACIA VIDA", "1111")).to eq(["Saúde", "certain"])
      expect(proposed("FARMACIA VIDA", "2222")).to eq(["Cartões adicionais", "certain"])
      expect(proposed("LIVRARIA NOVA", "2222")).to eq(["Cartões adicionais", "suggested"])
      expect(propose("LIVRARIA NOVA", "2222")).to have_attributes(reason: :card, uses: 4, of: 5)
      expect(proposed("LIVRARIA NOVA", "1111")).to eq([nil, "new"])
    end

    it "starts over from a corrected certainty" do
      corrected = entry("Mercado Bom #0042", "1111").tap(&:save!)
      Entry.confirm([corrected.id] => categories["Casa"].id)

      accepted = entry("MERCADO BOM", "1111").tap(&:save!)
      expect(proposed("MERCADO BOM", "1111")).to eq(["Casa", "suggested"])
      Entry.confirm([accepted.id] => categories["Casa"].id)

      expect(proposed("MERCADO BOM", "1111")).to eq(["Casa", "certain"])
    end
  end

  it "takes the name on any card when it was seen less than twice on this one" do
    learn "FEIRA", "1111", "Mercado", "Mercado"
    learn "FEIRA", "2222", "Lazer"

    expect(propose("FEIRA", "2222")).to have_attributes(category: categories["Mercado"], group: "suggested", uses: 2, of: 3)
    expect(propose("FEIRA")).to have_attributes(reason: :name)
  end

  it "is certain from 90% on, and only with 100% after a correction" do
    learn "PADARIA", "1111", *["Mercado"] * 9, "Lazer"
    expect(proposed("PADARIA", "1111")).to eq(["Mercado", "certain"])

    Entry.where(category: categories["Lazer"]).update_all(forgotten: true)
    expect(proposed("PADARIA", "1111")).to eq(["Mercado", "certain"])
    learn "PADARIA", "1111", "Casa"
    expect(proposed("PADARIA", "1111")).to eq(["Mercado", "suggested"])
  end

  it "breaks a tie with the most recent" do
    learn "LOJA", "1111", "Casa", "Lazer"

    expect(proposed("LOJA", "1111")).to eq(["Lazer", "suggested"])
  end

  it "doesn't learn from the other direction, nor propose what was archived" do
    learn "LOJA", "1111", "Casa", "Casa"
    expect(proposed("LOJA", "1111", amount_cents: 50_00)).to eq([nil, "new"])

    categories["Casa"].archive
    expect(proposed("LOJA", "1111")).to eq([nil, "new"])
  end

  it "goes by the card only for purchases, with enough of them" do
    learn "A", "2222", *["Casa"] * 4
    expect(proposed("NOVA", "2222")).to eq([nil, "new"])

    learn "B", "2222", "Casa"
    expect(proposed("NOVA", "2222")).to eq(["Casa", "suggested"])
    expect(proposed("NOVA", "2222", amount_cents: 50_00)).to eq([nil, "new"])

    learn "C", "2222", "Lazer", "Lazer", "Lazer"
    expect(proposed("NOVA", "2222")).to eq([nil, "new"])
  end

  it "recognizes the payment of a bill, until it learns better" do
    bill_payment = ["Pagamento de fatura", "suggested"]
    account = create(:account)

    expect(proposed("PGTO FATURA CARTAO 1234", account:)).to eq(bill_payment)
    expect(proposed("DEBITO AUTOMATICO", account:, operation_type: "PAGAMENTO_FATURA")).to eq(bill_payment)
    expect(proposed("PAGAMENTO RECEBIDO", amount_cents: 500_00)).to eq(bill_payment)
    expect(proposed("PAGAMENTO RECEBIDO", amount_cents: 500_00, account:)).to eq([nil, "new"])
  end

  it "shows the guess of the AI as a guess" do
    expect(propose("NOVA", guessed_category: categories["Lazer"])).
      to have_attributes(category: categories["Lazer"], group: "new", reason: :guess)
  end
end
