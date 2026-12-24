# frozen_string_literal: true

require "rails_helper"

RSpec.describe Review do
  let(:review) { described_class.new }

  def move(cents, days_ago = 0, **)
    create(:entry, amount_cents: cents, occurred_on: days_ago.days.ago, **)
  end

  it "makes one item of the two ends of a transfer" do
    out, arrived = move(-100_00, 1), move(100_00)
    other = move(-100_00, 3)

    expect(review.items.map(&:entries)).to contain_exactly([out, arrived], [other])
    expect(review.group("suggested").sole).to have_attributes(pair?: true, key: "#{out.id}-#{arrived.id}")
    expect(review.proposal_of(arrived.id)).to have_attributes(category: Category.transfer, reason: :transfer)
    expect(review.unknown).to eq([other])
  end

  it "doesn't pair what can't be a transfer" do
    account = create(:account)
    move(-1_00, account:) && move(1_00, account:)
    move(-2_00) && move(2_00, account: create(:account, :card))
    move(-3_00, 5) && move(3_00)
    move(-4_00, not_transfer: true) && move(4_00)
    move(-5_00, description: "PAGAMENTO FATURA") && move(5_00)
    salary = create_list(:entry, 2, :confirmed, description: "SALARIO", amount_cents: 6_00, category: Category.salary).first
    move(-6_00) && move(6_00, description: salary.description)

    expect(review.items.select(&:pair?)).to be_empty
  end

  it "is certain of a transfer when it is certain of both ends" do
    { "PIX PARA ANA" => -7_00, "PIX DE BIA" => 7_00 }.each do |description, amount_cents|
      create_list(:entry, 2, :confirmed, description:, amount_cents:, category: Category.transfer)
      move(amount_cents, description:)
    end

    expect(review.group("certain").sole).to be_pair
  end

  it "counts what is from before the connection and has no category" do
    create(:entry, account: create(:account, review_since: Date.tomorrow))
    move(-1_00)

    expect(review.older_count).to eq(1)
  end
end
