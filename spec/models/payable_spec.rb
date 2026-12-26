# frozen_string_literal: true

require "rails_helper"

RSpec.describe Payable do
  let!(:payable) do
    travel_to Time.zone.local(2026, 10, 1, 12)
    create(:payable, amount: "900", due_day: 10)
  end

  before do
    [10, 11, 12].each { create(:entry, amount_cents: -900_00, occurred_on: Date.new(2026, it, 10)) }
    travel_to Time.zone.local(2026, 12, 20, 12)
  end

  def late = Payable::Calendar.new.pressing.map(&:date)

  it "keeps the months already paid when the amount changes" do
    expect { payable.update!(amount: "950", due_day: 5) }.not_to change { late }.from([])

    travel_to Time.zone.local(2027, 1, 6, 12)
    expect(late).to eq([Date.new(2027, 1, 5)])
  end

  it "looks for the payment of this month again when the name changes" do
    payable.update!(bank_text: "Vivo")
    expect(late).to eq([Date.new(2026, 12, 10)])

    create(:entry, amount_cents: -880_00, description: "VIVO FIBRA")
    expect(late).to be_empty
  end
end
