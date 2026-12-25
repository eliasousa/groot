# frozen_string_literal: true

require "rails_helper"

RSpec.describe Entry::Matcher do
  def entry(**attributes)
    build(:entry, **{ description: "LOJA", external_id: SecureRandom.hex }.merge(attributes))
  end

  def matches(entries, rows) = described_class.new(entries, rows).matches.values

  it "goes by the ids, even when everything else changed" do
    ids = [{ external_id: "a" }, { provider_id: "b" }, { external_id: nil, organizze_id: "c" }, { external_id: nil, ofx_id: "d" }]
    entries = ids.map { entry(**it) }
    rows = ids.
      map { entry(description: "OUTRA", amount_cents: -1, **it) }

    expect(matches(entries, rows)).to eq(entries)
  end

  it "finds what was written again with another id, one for one and the closest day first" do
    far, near = entry(occurred_on: 3.days.ago), entry(occurred_on: 1.day.ago)

    expect(matches([far, near], [entry])).to eq([near])
    expect(matches([far, near], [entry, entry, entry])).to eq([near, far])
    expect(matches([entry(occurred_on: 4.days.ago)], [entry])).to be_empty
    expect(matches([entry(installment: 1)], [entry(installment: 2)])).to be_empty
    expect(matches([entry(installment: 2)], [entry(installment: 2)]).size).to eq(1)
  end

  it "accepts more days between Organizze and the bank" do
    old = entry(external_id: nil, organizze_id: "1", occurred_on: 5.days.ago)

    expect(matches([old], [entry])).to eq([old])
    expect(matches([entry(external_id: nil, organizze_id: "1", occurred_on: 6.days.ago)], [entry])).to be_empty
  end

  it "takes the same purchase on another day as another one, between two files" do
    old = entry(external_id: nil, ofx_id: "1")

    expect(matches([old], [entry(external_id: nil, ofx_id: "2")])).to eq([old])
    expect(matches([old], [entry(external_id: nil, ofx_id: "2", occurred_on: 1.day.ago)])).to be_empty
    expect(matches([old], [entry(occurred_on: 4.days.ago)])).to eq([old])
  end

  it "finds what the owner typed when it comes from a file or the bank" do
    typed = entry(description: "Almoço", external_id: nil)

    expect(matches([typed], [entry(external_id: nil, ofx_id: "1", occurred_on: 2.days.ago)])).to eq([typed])
    expect(matches([typed], [entry])).to eq([typed])
  end

  it "tells two of the same amount by the day, when they are close" do
    today = entry(description: "Fulana", external_id: nil, organizze_id: "1")
    before = entry(description: "Fulana Alfa", external_id: nil, organizze_id: "2", occurred_on: 1.day.ago)

    expect(matches([before, today], [entry(description: "PIX"), entry(description: "PIX", occurred_on: 1.day.ago)])).
      to eq([today, before])
  end

  it "finds what was renamed in Organizze by the amount, when there is no doubt" do
    renamed = entry(description: "Presente da Bia", external_id: nil, organizze_id: "1")

    expect(matches([renamed], [entry])).to eq([renamed])
    expect(described_class.new([renamed], [entry]).matches(loose: false)).to be_empty
    expect(matches([renamed], [entry, entry(description: "BAR")])).to be_empty
    expect(matches([entry(description: "BAR")], [entry])).to be_empty
    expect(matches([entry(description: "BAR", organizze_id: "2")], [entry])).to be_empty
  end
end
