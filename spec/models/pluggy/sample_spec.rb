# frozen_string_literal: true

require "rails_helper"

RSpec.describe Pluggy::Sample do
  # In the middle of the month, the end and the first day, since its past depends on the day it is loaded.
  [Time.zone.local(2026, 12, 24, 9), Time.zone.local(2027, 3, 1, 9), Time.zone.local(2027, 1, 31, 9)].each do |now|
    it "has something in every group when loaded on #{now.to_date}" do
      travel_to now
      described_class.load
      review = Review.new

      expect(Entry::Proposal::GROUPS.map { review.group(it).size }).to all(be >= 3)
      expect(review.group("suggested").count(&:pair?)).to eq(1)
      expect(review.group("suggested").map { it.entry.description }).to include("UBER TRIP", "LIVRARIA NOVA", "CINEMA CENTRAL")
      expect(BankConnection.all.filter_map(&:problem)).to eq(["reauthorize"])
      expect(Account.card.sole.current_bill).to have_attributes(due_on: be >= Date.current, total_cents: be_positive)
    end
  end

  it "goes on by itself, and brings nothing twice" do
    travel_to Time.zone.local(2026, 12, 24, 9)
    described_class.load
    expect { BankConnection.sync_all }.not_to change(Entry, :count)

    travel_to Time.zone.local(2027, 1, 6, 9)
    expect { BankConnection.sync_all }.to change(Entry, :count).by(2)
    expect(Entry.where.not(missing_since: nil)).to be_empty
  end

  it "never goes where there are real banks" do
    create(:bank_access)

    expect { described_class.load }.to raise_error(/banks here already/)
  end
end
