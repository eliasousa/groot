# frozen_string_literal: true

require "rails_helper"

RSpec.describe LocalizedDecimal do
  subject(:type) { described_class.new(precision: 18, scale: 8) }

  {
    "100" => "100", "1.200,50" => "1200.5", "1.234.567" => "1234567", "48.20" => "48.2", "0,004" => "0.004",
    "0.004" => "0.004", "R$ 40" => "40", "US$ 1.500,25" => "1500.25", "0,00000001" => "0.00000001"
  }.each do |typed, number|
    it "reads #{typed.inspect} as #{number}" do
      expect(type.cast(typed)).to eq(BigDecimal(number))
    end
  end

  ["abc", "-5", "1,2,3", "1.20.3", "12.34,5", "0,000000001"].each do |typed|
    it "doesn't read #{typed.inspect}" do
      expect(type.cast(typed)).to be_nil
    end
  end

  it "keeps the blank blank and takes numbers as they are" do
    expect(type.cast("")).to be_nil
    expect(type.cast(0.004)).to eq(BigDecimal("0.004"))
  end
end
