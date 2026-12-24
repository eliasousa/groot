# frozen_string_literal: true

require "rails_helper"

RSpec.describe Entry::Accuracy do
  it "counts what was accepted without a change, by month and group" do
    travel_to Time.zone.local(2026, 12, 15, 12)
    right, wrong = create_list(:category, 2)
    confirm = lambda do |group, chosen, confirmed_at = Time.current, proposed = right|
      create(:entry, :confirmed, category: chosen, proposed_category: proposed, proposed_group: group, confirmed_at:)
    end
    3.times { confirm.call("certain", right) }
    confirm.call("certain", wrong)
    confirm.call("new", right)
    confirm.call("new", right, Time.current, nil)
    confirm.call("suggested", wrong, Time.zone.local(2026, 11, 30, 23))

    december, november = described_class.by_month.values
    expect(described_class.by_month.keys).to eq([Date.new(2026, 12, 1), Date.new(2026, 11, 1)])
    expect(december.transform_values { [it.accepted, it.total, it.percent] }).to eq("certain" => [3, 4, 75], "guess" => [1, 1, 100])
    expect(november.transform_values(&:percent)).to eq("suggested" => 0)
  end
end
