FactoryBot.define do
  factory :bank_account do
    association :user
    account_type { BankAccount.account_types.except("system").keys.sample }
    balance { 0 }
    status { "active" }

    trait :system do
      association :user, :system
      account_number { BankAccount::SYSTEM_ACCOUNT_NUMBER }
      account_type { BankAccount::SYSTEM_ACCOUNT_TYPE }
      balance { BankAccount::SYSTEM_INITIAL_BALANCE }
    end

    trait :inactive do
      status { "inactive" }
    end
  end
end
