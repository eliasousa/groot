# frozen_string_literal: true

require "rails_helper"

RSpec.describe Ofx::Import do
  let(:account) { create(:account, name: "Conta Um", review_since: nil) }

  def import(content, into: account)
    described_class.new(file: ofx_upload(content), account_id: into.id).tap(&:run)
  end

  def uber(id, day) = ofx_transaction(id, "UBER", "-10.00", day)

  it "brings each one once, even when the files have days in common" do
    expect(import(ofx(uber("1", "2026-11-30"), uber("2", "2026-11-30"))).count).to eq(2)
    expect(import(ofx(uber("1", "2026-11-30"), uber("2", "2026-11-30"), uber("3", "2026-12-01"))).count).to eq(1)
    # The same purchases, from a bank that gives them other ids each time.
    expect(import(ofx(uber("8", "2026-11-30"), uber("9", "2026-11-30"))).count).to eq(0)

    expect(Entry.pluck(:occurred_on).tally).to eq(Date.new(2026, 11, 30) => 2, Date.new(2026, 12, 1) => 1)
  end

  it "takes two with the same id as two" do
    content = ofx(uber("0", "2026-12-01"), uber("0", "2026-12-02"), uber("0", "2026-12-02"))

    expect([import(content), import(content)].map(&:count)).to eq([3, 0])
  end

  it "puts all of it to review, and leaves a connected bank as it was" do
    travel_to Time.zone.local(2026, 12, 20, 12)
    import(ofx(uber("1", "2026-10-05"), uber("2", "2026-11-05")))
    expect(account.reload.review_since).to eq(Date.new(2026, 10, 5))
    import(ofx(uber("3", "2026-12-05")))
    expect(account.reload.review_since).to eq(Date.new(2026, 10, 5))
    expect(Entry.to_review.count).to eq(3)

    connected = create(:account, bank_connection: create(:bank_connection), review_since: Date.new(2026, 12, 1))
    import(ofx(uber("1", "2026-10-05"), account: "2"), into: connected)
    expect(connected.reload.review_since).to eq(Date.new(2026, 12, 1))
  end

  it "finds what was typed, keeping its category, and changes nothing the bank brought" do
    typed = create(:entry, :confirmed, account:, description: "Táxi", occurred_on: Date.new(2026, 12, 2))
    category = typed.category
    from_bank = create(:entry, account:, description: "Uber do banco", amount_cents: -20_00, external_id: "a", occurred_on: Date.new(2026, 12, 9))

    expect(import(ofx(uber("1", "2026-12-01"), ofx_transaction("2", "UBER", "-20.00", "2026-12-10"))).count).to eq(0)
    expect(typed.reload).to have_attributes(description: "UBER", occurred_on: Date.new(2026, 12, 1), category:, manual?: false)
    expect(from_bank.reload).to have_attributes(description: "Uber do banco", occurred_on: Date.new(2026, 12, 9), ofx_id: be_present)
  end

  it "says what is wrong, and brings nothing" do
    other = create(:account, name: "Conta Dois")
    import(ofx(uber("1", "2026-12-01"), account: "2"), into: other)
    two = ofx(uber("1", "2026-12-01")).sub("<CURDEF>BRL", "<BANKACCTFROM><ACCTID>9</BANKACCTFROM>")

    messages = ["nada", ofx, two, ofx(uber("1", "2026-12-01"), account: "2")].map { import(it).errors[:file].sole }
    expect(messages).to match([/não foi possível ler/, /não tem nenhum lançamento/, /mais de uma conta/, /é de Conta Dois/])
    expect(account.entries).to be_empty
  end

  it "accepts a file that doesn't say whose it is" do
    content = ofx(uber("1", "2026-12-01")).sub(%r{<BANKACCTFROM>.*</BANKACCTFROM>}m, "")

    expect(import(content).count).to eq(1)
    expect(account.reload.ofx_key).to be_nil
  end
end
