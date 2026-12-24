# frozen_string_literal: true

require "rails_helper"

RSpec.describe Category do
  before { described_class.start }

  it "starts with what the budget and the app need, once" do
    expect { described_class.start }.not_to change(described_class, :count)
    expect(BudgetPlan.current.shares.to_h { [it.category.name, it.percent] }).to eq(BudgetPlan::DEFAULT)
    expect(described_class.internal.pluck(:key)).to contain_exactly("transfer", "bill_payment")
  end

  it "tells names apart as people read them" do
    expect(described_class.new(name: " prazêres ", kind: "expense")).not_to be_valid
    expect(described_class.new(name: "Prazeres", kind: "income")).to be_valid
    expect(described_class.new(name: "Prazeres", parent: described_class.named("Conforto"))).to be_valid
  end

  it "goes one level deep, and takes the kind of its parent" do
    market = described_class.create!(name: "Mercado", parent: described_class.named("Custos Fixos"))

    expect(market).to have_attributes(kind: "expense", full_name: "Custos Fixos › Mercado", principal: market.parent)
    expect(described_class.new(name: "Feira", parent: market)).not_to be_valid
    expect(described_class.new(name: "Pix", parent: described_class.transfer)).not_to be_valid
  end

  it "archives with what is inside, and brings back one by one" do
    parent = create(:category, name: "Lazer")
    child = create(:category, name: "Cinema", parent:)

    expect(parent.archive).to be_truthy
    expect(child.reload).to be_archived
    expect(child.unarchive).to be(false)
    expect(parent.unarchive).to be(true)
    expect(child.reload.unarchive).to be(true)
  end

  it "doesn't archive what the app needs, nor what has a part of the salary" do
    expect(described_class.salary.archive).to be(false)
    category = described_class.named("Metas")
    expect(category.archive).to be(false)
    expect(category.errors.full_messages.sole).to include("tem uma parte do salário")
  end
end
