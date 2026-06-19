require "factory_bot_rails"
# faker + factoryBot использую по настоятельной рекомендации ментора
SEEDS_EXECUTED_KEY = "seeds_executed"
DEMO_PASSWORD = "password"
DEMO_USERS = [
  {
    name: "Ivan Ivanov",
    address: "Moscow",
    email: "ivan@example.com"
  },
  {
    name: "Petr Petrov",
    address: "Saint Petersburg",
    email: "petr@example.com"
  },
  {
    name: "Anna Smirnova",
    address: "Kazan",
    email: "anna@example.com"
  }
].freeze

FactoryBot.find_definitions if FactoryBot.factories.count.zero?

Faker::Config.locale = :en

def seeds_executed_at
  internal_metadata[SEEDS_EXECUTED_KEY]
end

def mark_seeds_executed!
  internal_metadata[SEEDS_EXECUTED_KEY] = Time.current.iso8601
end

def internal_metadata
  ActiveRecord::Base.connection_pool.internal_metadata
end

def demo_data_present?
  User.where.not(email: BankAccount::SYSTEM_USER_EMAIL).exists?
end

def clean_existing_data!
  return unless Rails.env.development?

  puts "Cleaning existing data..."
  Delayed::Job.delete_all if defined?(Delayed::Job)
  Operation.destroy_all
  Bill.destroy_all
  OperationExport.destroy_all
  BankAccount.destroy_all
  User.destroy_all
end

def create_system_account!
  BankAccount.system_account!.tap do |account|
    account.user.update!(status: "active")
    account.update!(
      account_type: BankAccount::SYSTEM_ACCOUNT_TYPE,
      balance: BankAccount::SYSTEM_INITIAL_BALANCE,
      status: "active"
    )
  end
end

def create_users!
  demo_users = DEMO_USERS.map do |attributes|
    FactoryBot.create(
      :user,
      **attributes,
      phone_number: unique_phone_number,
      password: DEMO_PASSWORD,
      status: "active"
    )
  end

  generated_users = 15.times.map { FactoryBot.create(:user, password: DEMO_PASSWORD) }

  demo_users + generated_users
end

def create_bank_accounts_for!(users)
  users.each_with_object({}) do |user, accounts_by_user|
    accounts_by_user[user] = %w[debit savings].map do |account_type|
      FactoryBot.create(:bank_account, user: user, account_type: account_type).tap do |account|
        operation = Operation.deposit!(
          destination_account: account,
          amount: Faker::Number.between(from: 25_000, to: 95_000),
          description: "Initial account funding",
          notify: false
        )
        backdate_operation!(operation)
      end.reload
    end
  end
end

def create_transfers!(accounts)
  30.times do
    source_account = accounts.select { |account| account.reload.balance > 1_000 }.sample
    next if source_account.blank?

    destination_account = (accounts - [ source_account ]).sample
    amount = bounded_amount(source_account, max: 8_000)
    next if amount.blank?

    operation = Operation.transfer!(
      source_account: source_account,
      destination_account: destination_account,
      amount: amount,
      description: Faker::Commerce.product_name,
      notify: false
    )
    backdate_operation!(operation)
  end
end

def create_withdrawals!(accounts)
  10.times do
    source_account = accounts.select { |account| account.reload.balance > 1_000 }.sample
    next if source_account.blank?

    amount = bounded_amount(source_account, max: 5_000)
    next if amount.blank?

    operation = Operation.withdraw!(
      source_account: source_account,
      amount: amount,
      description: "Cash withdrawal",
      notify: false
    )
    backdate_operation!(operation)
  end
end

def create_bills!(users, accounts_by_user)
  bills = 30.times.map do
    issuer, payer = users.sample(2)
    destination_account = accounts_by_user.fetch(issuer).sample
    payer_account = accounts_by_user.fetch(payer).max_by(&:balance)
    amount = bounded_amount(payer_account, max: 6_000) || 500

    FactoryBot.create(
      :bill,
      issuer: issuer,
      payer: payer,
      destination_account: destination_account,
      amount: amount,
      due_date: Faker::Time.forward(days: 30),
      issued_at: Faker::Time.backward(days: 20),
      description: Faker::Commerce.product_name
    )
  end

  bills.first(6).each do |bill|
    source_account = accounts_by_user.fetch(bill.payer).select { |account| account.reload.balance >= bill.amount }.sample
    next if source_account.blank?

    operation = Operation.bill_payment!(bill: bill, source_account: source_account, notify: false)
    backdate_operation!(operation)
    bill.update_columns(
      paid_at: operation.performed_at,
      updated_at: operation.performed_at
    )
  end

  bills.last(2).each { |bill| bill.update!(status: "revoked") }
end

def create_operation_exports!(users)
  users.sample(4).each_with_index do |user, index|
    trait = [ :pending, :processing, :completed, :failed ][index]
    FactoryBot.create(:operation_export, trait, user: user)
  end
end

def bounded_amount(account, max:)
  upper_bound = [ max, (account.balance * 0.25).floor ].min
  return if upper_bound < 100

  Faker::Number.between(from: 100, to: upper_bound)
end

def unique_phone_number
  loop do
    phone_number = Faker::Base.unique.numerify("79#########")
    return phone_number unless User.exists?(phone_number: phone_number)
  end
end

def backdate_operation!(operation)
  performed_at = Faker::Time.backward(days: 45)
  operation.update_columns(
    performed_at: performed_at,
    created_at: performed_at,
    updated_at: performed_at
  )
end

if demo_data_present?
  puts "Seeds already executed at #{seeds_executed_at || "unknown time"}"
else
  puts "Running seeds..."

  clean_existing_data!

  puts "Creating system account..."
  create_system_account!

  puts "Creating users..."
  users = create_users!

  puts "Creating bank accounts and initial funding operations..."
  accounts_by_user = create_bank_accounts_for!(users)
  accounts = accounts_by_user.values.flatten

  puts "Creating transfer and withdrawal operations..."
  create_transfers!(accounts)
  create_withdrawals!(accounts)

  puts "Creating bills and bill payment operations..."
  create_bills!(users, accounts_by_user)

  puts "Creating operation export examples..."
  create_operation_exports!(users)

  puts "Demo credentials:"
  DEMO_USERS.each do |user_attributes|
    puts "Email: #{user_attributes.fetch(:email)}"
  end
  puts "Password: #{DEMO_PASSWORD}"
  puts "Done!"

  mark_seeds_executed!
end
