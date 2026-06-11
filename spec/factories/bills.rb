FactoryBot.define do
  factory :bill do
    association :issuer, factory: :user
    association :payer, factory: :user
    destination_account { association(:bank_account, user: issuer) }
    amount { Faker::Number.decimal(l_digits: 3, r_digits: 2) }
    status { "issued" }
    due_date { Faker::Time.forward(days: 14) }
    issued_at { Time.current }
    description { Faker::Commerce.product_name }

    trait :revoked do
      status { "revoked" }
    end
  end
end
