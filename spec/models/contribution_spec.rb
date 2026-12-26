# frozen_string_literal: true

require "rails_helper"

RSpec.describe Contribution do
  let(:contribution) { create_worked_example.contributions.build(amount: "5.000").tap(&:suggest) }

  def quantities = Holding.order(:id).pluck(:quantity, :amount)

  # The first holdings are saved, and then this one is refused.
  def spoil_the_last = contribution.purchases.last.holding.update_columns(name: "")

  it "is recorded whole or not at all" do
    spoil_the_last

    expect { expect { contribution.record }.to raise_error(ActiveRecord::RecordInvalid) }.not_to change { quantities }
    expect(described_class.count).to eq(0)
  end

  it "is undone whole or not at all" do
    contribution.record
    spoil_the_last

    expect { expect { contribution.undo }.to raise_error(ActiveRecord::RecordInvalid) }.not_to change { quantities }
    expect(described_class.sole).to eq(contribution)
  end
end
