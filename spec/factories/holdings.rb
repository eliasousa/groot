# frozen_string_literal: true

FactoryBot.define do
  factory :holding do
    portfolio
    asset_class_key { "national_stocks" }
    sequence(:name) { "ACAO#{it}" }
    quantity { "100" }
    price { "40" }

    trait :international do
      asset_class_key { "international_stocks" }
    end

    trait :fixed_income do
      asset_class_key { "fixed_income" }
      sequence(:name) { "Tesouro #{it}" }
      quantity { nil }
      price { nil }
      amount { "12.000,00" }
    end
  end
end
