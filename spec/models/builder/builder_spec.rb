require "rails_helper"

RSpec.describe Operations::Builder, type: :model do
  let(:notify_job) { class_double(NotifyJob).as_stubbed_const }
  let(:turbo_streams_channel) { class_double(Turbo::StreamsChannel).as_stubbed_const }
  let(:bank_accounts_broadcaster) { class_double(BankAccounts::Broadcaster).as_stubbed_const }
  let(:ivan) { FactoryBot.create(:user, name: "Ivan Ivanov") }
  let(:petr) { FactoryBot.create(:user, name: "Petr Petrov") }
  let(:ivan_debit) { FactoryBot.create(:bank_account, user: ivan, account_type: "debit", balance: 2000) }
  let(:ivan_savings) { FactoryBot.create(:bank_account, user: ivan, account_type: "savings", balance: 2000) }
  let(:petr_debit) { FactoryBot.create(:bank_account, user: petr, account_type: "debit", balance: 4200) }
  let(:petr_savings) do
    FactoryBot.create(:bank_account, :inactive, user: petr, account_type: "savings", balance: 2500)
  end
  let!(:system_account) { FactoryBot.create(:bank_account, :system) }
  let(:issued_bill) do
    FactoryBot.create(
      :bill,
      issuer: ivan,
      payer: petr,
      destination_account: ivan_debit,
      amount: 1250
    )
  end
  let(:paid_bill) do
    FactoryBot.create(
      :bill,
      issuer: petr,
      payer: ivan,
      destination_account: petr_debit,
      source_account_id: ivan_savings.id,
      amount: 700,
      status: "paid",
      paid_at: Time.current
    )
  end

  before do
    allow(notify_job).to receive(:perform_later)
    allow(turbo_streams_channel).to receive(:broadcast_update_to)
    allow(bank_accounts_broadcaster).to receive(:broadcast_index_update_for)
  end

  describe ".transfer!" do
    it "creates transfer operation and moves money between accounts" do
      source_account = ivan_debit
      destination_account = petr_debit

      expect do
        @operation = described_class.transfer!(
          source_account: source_account,
          destination_account: destination_account,
          amount: 100,
          description: "Test transfer"
        )
      end.to change(Operation, :count).by(1)
        .and change { source_account.reload.balance }.by(-100)
        .and change { destination_account.reload.balance }.by(100)

      expect(@operation.operation_type).to eq("transfer")
      expect(@operation.source_account).to eq(source_account)
      expect(@operation.destination_account).to eq(destination_account)
      expect(@operation.amount).to eq(100)
      expect(@operation.status).to eq("completed")
    end

    it "enqueues operation notification after successful transaction" do
      source_account = ivan_debit
      destination_account = petr_debit

      operation = described_class.transfer!(
        source_account: source_account,
        destination_account: destination_account,
        amount: 100,
        description: "Test transfer"
      )

      expect(notify_job).to have_received(:perform_later)
        .with(
          event: "operation_created",
          payload: hash_including(
            operation_id: operation.id,
            operation_type: "transfer",
            amount: "100.0",
            status: "completed",
            source_account_id: source_account.id,
            destination_account_id: destination_account.id,
            bill_id: nil
          )
        )
    end

    it "does not enqueue operation notification when notify is false" do
      source_account = ivan_debit
      destination_account = petr_debit

      described_class.transfer!(
        source_account: source_account,
        destination_account: destination_account,
        amount: 100,
        description: "Test transfer",
        notify: false
      )

      expect(notify_job).not_to have_received(:perform_later)
    end
  end

  describe ".deposit!" do
    it "creates deposit operation from system account" do
      destination_account = ivan_debit

      expect do
        @operation = described_class.deposit!(
          destination_account: destination_account,
          amount: 100,
          description: "Test deposit"
        )
      end.to change(Operation, :count).by(1)
        .and change { destination_account.reload.balance }.by(100)

      expect(@operation.operation_type).to eq("deposit")
      expect(@operation.source_account).to eq(system_account)
      expect(@operation.destination_account).to eq(destination_account)
      expect(@operation.amount).to eq(100)
      expect(@operation.status).to eq("completed")
    end
  end

  describe ".withdraw!" do
    it "creates withdrawal operation to system account" do
      source_account = ivan_debit

      expect do
        @operation = described_class.withdraw!(
          source_account: source_account,
          amount: 100,
          description: "Test withdrawal"
        )
      end.to change(Operation, :count).by(1)
        .and change { source_account.reload.balance }.by(-100)

      expect(@operation.operation_type).to eq("withdrawal")
      expect(@operation.source_account).to eq(source_account)
      expect(@operation.destination_account).to eq(system_account)
      expect(@operation.amount).to eq(100)
      expect(@operation.status).to eq("completed")
    end
  end

  describe ".bill_payment!" do
    it "creates bill payment operation and moves money to bill destination account" do
      bill = issued_bill
      source_account = petr_debit
      destination_account = bill.destination_account

      expect do
        @operation = described_class.bill_payment!(
          bill: bill,
          source_account: source_account
        )
      end.to change(Operation, :count).by(1)
        .and change { source_account.reload.balance }.by(-bill.amount)
        .and change { destination_account.reload.balance }.by(bill.amount)

      expect(@operation.operation_type).to eq("bill_payment")
      expect(@operation.source_account).to eq(source_account)
      expect(@operation.destination_account).to eq(destination_account)
      expect(@operation.bill).to eq(bill)
      expect(@operation.amount).to eq(bill.amount)
      expect(@operation.status).to eq("completed")
    end
  end

  describe "validations" do
    it "raises record invalid when source and destination accounts are the same" do
      account = ivan_debit
      initial_balance = account.balance

      expect do
        expect do
          described_class.transfer!(
            source_account: account,
            destination_account: account,
            amount: 100,
            description: "Transfer to the same account"
          )
        end.to raise_error(ActiveRecord::RecordInvalid) { |error|
          expect(error.record.errors).to be_of_kind(:destination_account, :same_as_source)
        }
      end.not_to change(Operation, :count)

      expect(account.reload.balance).to eq(initial_balance)
      expect(notify_job).not_to have_received(:perform_later)
    end

    it "raises record invalid when account is inactive" do
      expect do
        expect do
          described_class.transfer!(
            source_account: petr_savings,
            destination_account: ivan_debit,
            amount: 100,
            description: "Transfer from inactive account"
          )
        end.to raise_error(ActiveRecord::RecordInvalid) { |error|
          expect(error.record.errors).to be_of_kind(:base, :inactive_account)
        }
      end.not_to change(Operation, :count)

      expect(notify_job).not_to have_received(:perform_later)
    end

    it "raises record invalid when source account has insufficient funds" do
      source_account = ivan_debit

      expect do
        expect do
          described_class.transfer!(
            source_account: source_account,
            destination_account: petr_debit,
            amount: source_account.balance + 1,
            description: "Transfer with insufficient funds"
          )
        end.to raise_error(ActiveRecord::RecordInvalid) { |error|
          expect(error.record.errors).to be_of_kind(:amount, :insufficient_funds)
        }
      end.not_to change(Operation, :count)

      expect(notify_job).not_to have_received(:perform_later)
    end

    it "raises record invalid when bill is not payable" do
      expect do
        expect do
          described_class.bill_payment!(
            bill: paid_bill,
            source_account: ivan_savings
          )
        end.to raise_error(ActiveRecord::RecordInvalid) { |error|
          expect(error.record.errors).to be_of_kind(:base, :bill_not_payable)
        }
      end.not_to change(Operation, :count)

      expect(notify_job).not_to have_received(:perform_later)
    end
  end
end
