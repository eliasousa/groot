# frozen_string_literal: true

require "rails_helper"

RSpec.describe Entry do
  it "gives the same key to names that only differ in numbers, punctuation, accents, spaces or capitals" do
    names = ["Mercado Bom #0042", "MERCADO BOM", "mercado-bom 12/12", "Mércado  Bom*"]

    expect(names.map { described_class.name_key(it) }.uniq).to eq(["mercadobom"])
    expect(described_class.name_key(" 123  456 ")).to eq("123 456")
  end

  it "asks to review what is from the connection on, until the end of the month, and wasn't taken back by the bank" do
    travel_to Time.zone.local(2026, 12, 10, 12)
    account = create(:account, review_since: Date.new(2026, 12, 1))
    entries = {
      today: {}, before: { occurred_on: Date.new(2026, 11, 30) }, this_month: { counted_on: Date.new(2026, 12, 31) },
      next_month: { counted_on: Date.new(2027, 1, 1) }, just_missing: { missing_since: 1.day.ago }, gone: { missing_since: 4.days.ago },
      no_connection: { account: create(:account, review_since: nil) }
    }.transform_values { create(:entry, account:, **it) }

    expect(described_class.to_review).to match_array(entries.values_at(:today, :this_month, :just_missing))
  end

  describe ".confirm" do
    let(:market) { create(:category, name: "Mercado") }
    let(:home) { create(:category, name: "Casa") }

    before { Category.start }

    def buy(**) = create(:entry, description: "MERCADO BOM", **)

    it "records what was proposed and what was chosen" do
      create_list(:entry, 2, :confirmed, description: "MERCADO BOM", category: market)
      accepted, changed, new = buy, buy, create(:entry)

      expect(described_class.confirm([accepted.id] => market.id, [changed.id] => home.id, [new.id] => home.id)).to eq(3)
      expect(accepted.reload).to have_attributes(category: market, proposed_group: "certain", proposed_category: market, confirmed?: true)
      expect(changed.reload).to have_attributes(category: home, proposed_group: "certain", proposed_category: market)
      expect(new.reload).to have_attributes(category: home, proposed_group: "new", proposed_category: nil)
    end

    it "forgets a name on every card when its certainty is corrected, but not in the other direction" do
      old = create_list(:entry, 2, :confirmed, description: "MERCADO BOM", category: market, card_last4: "1111")
      refund = create(:entry, :confirmed, description: "MERCADO BOM", category: market, amount_cents: 5_00)
      corrected = buy(card_last4: "2222")

      described_class.confirm([corrected.id] => home.id)

      expect(old.map { it.reload.forgotten }).to all(be(true))
      expect(refund.reload.forgotten).to be(false)
      expect(corrected.reload.forgotten).to be(false)
    end

    it "forgets income too, when that is what was wrong" do
      old = create_list(:entry, 2, :confirmed, description: "PIX", category: Category.salary, amount_cents: 5_00)
      corrected = create(:entry, description: "PIX", amount_cents: 5_00)

      described_class.confirm([corrected.id] => create(:category, kind: "income").id)

      expect(old.map { it.reload.forgotten }).to all(be(true))
    end

    it "takes what is from before the connection, which had no proposal" do
      older = buy(account: create(:account, review_since: Date.tomorrow))

      described_class.confirm([older.id] => home.id)

      expect(older.reload).to have_attributes(category: home, proposed_group: nil, proposed_category: nil)
    end

    it "keeps every correction made at once as an example" do
      create_list(:entry, 2, :confirmed, description: "MERCADO BOM", category: market)
      corrected = [buy, buy]

      described_class.confirm(corrected.to_h { [[it.id], home.id] })

      expect(Entry::Learning.new([buy]).proposal_for(buy)).to have_attributes(category: home, group: "certain")
    end

    it "learns from what is corrected later, forgetting only if a certainty had been accepted" do
      old = create_list(:entry, 2, :confirmed, description: "MERCADO BOM", category: market)
      accepted = buy
      described_class.confirm([accepted.id] => market.id)

      described_class.confirm([old.first.id] => home.id)
      expect(old.last.reload.forgotten).to be(false)
      expect(old.first.reload).to have_attributes(category: home, proposed_group: nil)

      described_class.confirm([accepted.id] => home.id)
      expect(old.map { it.reload.forgotten }).to all(be(true))
      expect(accepted.reload).to have_attributes(category: home, proposed_category: market, forgotten: false)
    end

    it "changes nothing with a category that isn't there, or the one it already has" do
      entry = create(:entry, :confirmed, category: market)
      home.archive

      expect(described_class.confirm([entry.id] => market.id)).to eq(0)
      expect(described_class.confirm([entry.id] => home.id, [0] => market.id)).to eq(0)
    end

    it "ties the two ends of a transfer, until one of them turns out to be something else" do
      out = create(:entry, amount_cents: -100_00)
      arrived = create(:entry, amount_cents: 100_00)

      described_class.confirm([out.id, arrived.id] => Category.transfer.id)
      expect(out.reload).to have_attributes(category: Category.transfer, counterpart: arrived)
      expect(arrived.reload.counterpart).to eq(out)

      described_class.confirm([out.id] => home.id)
      expect(out.reload.counterpart_id).to be_nil
      expect(arrived.reload).to have_attributes(category: Category.transfer, counterpart_id: nil)
    end

    it "ties nothing when only one of the ends is there" do
      out = create(:entry, amount_cents: -100_00)

      described_class.confirm([out.id, 0] => Category.transfer.id)
      expect(out.reload).to have_attributes(category: Category.transfer, counterpart_id: nil)
    end
  end
end
