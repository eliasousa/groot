# frozen_string_literal: true

FactoryBot.define do
  factory :bank_access do
    name { "Ana" }
    client_id { "11111111-1111-4111-8111-111111111111" }
    client_secret { "segredo" }
  end

  factory :bank_connection do
    bank_access
    item_id { SecureRandom.uuid }
    bank_name { "Banco Um" }
  end

  factory :account do
    kind { "checking" }
    sequence(:name) { "Conta #{it}" }
    review_since { Date.new(2000) }

    trait :card do
      kind { "card" }
      sequence(:name) { "Cartão #{it}" }
    end
  end

  factory :category do
    sequence(:name) { "Categoria #{it}" }
    kind { "expense" }
  end

  factory :payable do
    description { "Energia" }
    amount { "200,00" }
    due_day { 10 }
  end

  factory :entry do
    account
    sequence(:description) { "COMPRA #{("a".."zz").to_a[it]}" }
    amount_cents { -10_00 }
    occurred_on { Date.current }
    counted_on { occurred_on }

    trait :confirmed do
      category
      confirmed_at { Time.current }
      learned_at { Time.current }
    end
  end
end
