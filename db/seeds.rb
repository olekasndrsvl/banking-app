if ActiveRecord::InternalMetadata[:seeds_executed]
  puts "Seeds already executed at #{ActiveRecord::InternalMetadata[:seeds_executed]}"
else
  puts "Running seeds..."

  if Rails.env.development?
    puts "Cleaning existing data..."
    Operation.destroy_all
    Bill.destroy_all
    BankAccount.destroy_all
    User.destroy_all
  end

  puts "Creating users..."

  system_user = User.create!(
    name: "System",
    address: "Internal",
    phone_number: "70000000000",
    email: "system@example.com",
    password: "password",
    status: "active"
  )

  users = [
    User.create!(
      name: "Ivan Ivanov",
      address: "Moscow",
      phone_number: "79000000001",
      email: "ivan@example.com",
      password: "password",
      status: "active"
    ),
    User.create!(
      name: "Petr Petrov",
      address: "Saint Petersburg",
      phone_number: "79000000002",
      email: "petr@example.com",
      password: "password",
      status: "active"
    ),
    User.create!(
      name: "Anna Smirnova",
      address: "Kazan",
      phone_number: "79000000003",
      email: "anna@example.com",
      password: "password",
      status: "active"
    )
  ]

  puts "Creating bank accounts..."

  system_account = BankAccount.create!(
    user: system_user,
    account_number: BankAccount::SYSTEM_ACCOUNT_NUMBER,
    account_type: "system",
    balance: 10000000,
    status: "active"
  )

  accounts = []

  users.each do |user|
    2.times do
      accounts << BankAccount.create!(
        user: user,
        account_number: SecureRandom.hex(10),
        account_type: %w[debit savings].sample,
        balance: rand(1000..5000),
        status: "active"
      )
    end
  end

  puts "Creating operations..."

  20.times do
    source = accounts.sample
    destination = accounts.reject { |a| a == source }.sample

    Operation.create!(
      operation_type: "transfer",
      amount: rand(100..1000),
      source_account: source,
      destination_account: destination,
      status: "completed",
      description: "Test transfer",
      performed_at: Time.current
    )
  end

  puts "Creating bills..."

  bills = []

  5.times do
    issuer = users.sample
    payer = (users - [ issuer ]).sample

    destination_account = issuer.bank_accounts.first

    bills << Bill.create!(
      issuer: issuer,
      payer: payer,
      destination_account: destination_account,
      amount: rand(200..1500),
      status: "issued",
      due_date: 5.days.from_now,
      issued_at: Time.current,
      description: "Payment for services"
    )
  end

  puts "Paying some bills..."

  bills.first(3).each do |bill|
    payer_account = bill.payer.bank_accounts.first

    Operation.create!(
      operation_type: "bill_payment",
      amount: bill.amount,
      source_account: payer_account,
      destination_account: bill.destination_account,
      bill: bill,
      status: "completed",
      description: "Bill payment",
      performed_at: Time.current
    )

    bill.update!(
      status: "paid",
      paid_at: Time.current
    )
  end
  puts "Demo credentials:"
  puts "Email: ivan@example.com"
  puts "Password: password"
  puts "Done!"
  ActiveRecord::InternalMetadata[:seeds_executed] = Time.current.to_s
  end
