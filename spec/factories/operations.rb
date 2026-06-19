FactoryBot.define do
  factory :operation do
    association :source_account, factory: :bank_account
    association :destination_account, factory: :bank_account
    operation_type { "transfer" }
    amount { Faker::Number.decimal(l_digits: 3, r_digits: 2) }
    status { "completed" }
    description { Faker::Commerce.product_name }
    performed_at { Time.current }

    trait :deposit do
      operation_type { "deposit" }
    end

    trait :withdrawal do
      operation_type { "withdrawal" }
    end

    trait :bill_payment do
      operation_type { "bill_payment" }
      association :bill
    end
  end
end
