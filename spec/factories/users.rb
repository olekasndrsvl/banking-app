FactoryBot.define do
  factory :user do
    name { Faker::Name.name }
    address { Faker::Address.full_address }
    phone_number { Faker::Base.unique.numerify("79#########") }
    email { Faker::Internet.unique.email(domain: "example.com") }
    password { "password" }
    status { "active" }

    trait :inactive do
      status { "inactive" }
    end

    trait :system do
      name { "System" }
      address { "Internal" }
      phone_number { BankAccount::SYSTEM_USER_PHONE }
      email { BankAccount::SYSTEM_USER_EMAIL }
      password { SecureRandom.hex(16) }
    end
  end
end
