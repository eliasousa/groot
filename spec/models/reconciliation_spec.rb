# frozen_string_literal: true

require "rails_helper"

RSpec.describe Reconciliation do
  let(:card) { create(:account, :card, review_since: nil) }

  def row(description, cents, day, **) = build(:entry, account: nil, description:, amount_cents: cents, occurred_on: Date.new(2026, 11, day), **)

  def typed(description, cents, day, **) = create(:entry, :confirmed, account: card, description:, amount_cents: cents, occurred_on: Date.new(2026, 11, day), **)

  def names(entries) = entries.map(&:description)

  # The days it is about, with nothing to say of them.
  def check(*rows)
    ends = [1, 30].map { |day| typed("Ponta #{day}", -1, day) && row("PONTA", -1, day) }
    described_class.new(card, [*rows, *ends])
  end

  it "tells what is missing, what has another amount and what only was typed" do
    typed("Feira", -45_90, 10)
    typed("Almoço", -30_00, 12)
    typed("Cinema", -64_00, 15)
    found = check(row("FEIRA LIVRE", -49_50, 11), row("IFD*REST", -30_00, 13), row("POSTO", -200_00, 20))

    expect(found.matched_count).to eq(3)
    expect(names(found.missing)).to eq(["POSTO"])
    expect(found.different.map { [it.row.description, it.entry.description] }).to eq([["FEIRA LIVRE", "Feira"]])
    expect(names(found.extra)).to eq(["Cinema"])
    expect(found).not_to be_none
    expect(described_class.new(card, [row("PONTA", -1, 1)])).to be_none
  end

  it "takes two with other amounts as the same only when there is no doubt" do
    typed("Farmácia", -50_00, 10)
    typed("Pix Maria", -10_00, 20)
    close = row("DROGARIA", -55_00, 12)

    expect(check(close).different.map(&:row)).to eq([close])
    expect(check(close, row("DROGA", -45_00, 9)).different).to be_empty
    expect(check(row("DROGARIA", -61_00, 12), row("FARMACIA", -55_00, 14), row("FARMACIA", 55_00, 10), row("PIX JOAO", -90_00, 20)).different).to be_empty
  end

  it "changes the whole purchase for its installment" do
    fridge = typed("Geladeira", -1_000_00, 10)
    found = check(row("MAGAZINE", -333_33, 10, installment: 1, installments: 3))

    found.adjust(different: [found.key(found.different.sole.row)])

    expect(fridge.reload).to have_attributes(description: "Geladeira", amount_cents: -333_33, installment: 1, installments: 3)
  end

  it "puts each installment in the month it is of" do
    typed("Sofá", -100_00, 7, installment: 3, installments: 10)
    found = check(row("SOFA", -100_00, 7, occurred_on: Date.new(2026, 9, 7), installment: 3, installments: 10),
                  row("TV", -50_00, 8, installment: 2, installments: 5))

    expect(found.period).to eq(Date.new(2026, 11, 1)..Date.new(2026, 11, 30))
    expect(names(found.missing)).to eq(["TV"])
    expect(found.rows.find { it.description == "SOFA" }).to have_attributes(occurred_on: Date.new(2026, 11, 7), purchased_on: Date.new(2026, 9, 7))
    alone = described_class.new(card, [row("TV", -50_00, 8, installment: 2, installments: 5)])
    expect(alone.period).to eq(Date.new(2026, 11, 8)..Date.new(2026, 11, 8))
  end

  it "warns of what may be in another bill, and not in a statement" do
    found = check
    expect([3, 4, 27, 28].map { found.in_another_bill?(row("X", -1, it)) }).to eq([true, false, false, true])
    account = described_class.new(create(:account), [row("X", -1, 1)])
    expect(account.in_another_bill?(row("X", -1, 1))).to be(false)
  end

  it "adjusts only what was chosen, and nothing when it is asked again" do
    feira, cinema, kept = typed("Feira", -45_90, 10), typed("Cinema", -64_00, 15), typed("Livro", -20_00, 16)
    from_file = typed("TARIFA", -5_00, 17, ofx_id: "a")
    found = check(row("FEIRA LIVRE", -49_50, 11), row("POSTO", -200_00, 20, ofx_id: "b"), row("BAR", -9_00, 20), row("PADARIA", -8_00, 20))
    again = described_class.resume(found.token)
    picks = {
      missing: [found.key(found.missing.second)], different: [found.key(found.different.sole.row)], extra: [cinema.id.to_s, from_file.id.to_s]
    }

    expect(again.adjust(**picks)).to have_attributes(launched: 1, total: 3)
    expect(Entry.find_by(description: found.missing.second.description)).to have_attributes(
      account: card, counted_on: Date.new(2026, 11, 20), confirmed?: false, manual?: true
    )
    expect(feira.reload).to have_attributes(description: "Feira", amount_cents: -49_50, occurred_on: Date.new(2026, 11, 10))
    expect(Entry.where(id: [cinema, kept, from_file])).to contain_exactly(kept, from_file)
    expect(card.reload.review_since).to eq(Date.new(2026, 11, 20))
    expect(Entry.to_review).to contain_exactly(Entry.find_by(confirmed_at: nil))

    expect(described_class.resume(found.token).adjust(**picks)).to have_attributes(launched: 0, total: 0)
  end

  it "only comes back from what it wrote, for an account with no bank" do
    token = check.token
    expect(described_class.resume("x")).to be_nil
    card.update!(bank_connection: create(:bank_connection))
    expect(described_class.resume(token)).to be_nil
  end
end
