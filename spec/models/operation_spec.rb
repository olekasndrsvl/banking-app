require "rails_helper"

RSpec.describe Operation, type: :model do
  let(:builder) { class_double(Operations::Builder).as_stubbed_const }
  let(:ivan) { FactoryBot.create(:user, name: "Ivan Ivanov") }
  let(:petr) { FactoryBot.create(:user, name: "Petr Petrov") }
  let(:ivan_debit) { FactoryBot.create(:bank_account, user: ivan, account_type: "debit") }
  let(:petr_debit) { FactoryBot.create(:bank_account, user: petr, account_type: "debit") }
  let(:issued_bill) do
    FactoryBot.create(:bill, issuer: ivan, payer: petr, destination_account: ivan_debit)
  end
  let(:transfer_to_petr) do
    FactoryBot.create(:operation, source_account: ivan_debit, destination_account: petr_debit)
  end

  describe ".transfer!" do
    it "delegates transfer creation to builder" do
      source_account = ivan_debit
      destination_account = petr_debit
      created_operation = instance_double(described_class)

      expect(builder).to receive(:transfer!)
                           .with(
                             source_account: source_account,
                             destination_account: destination_account,
                             amount: 100,
                             description: "Test transfer",
                             notify: true
                           )
                           .and_return(created_operation)

      expect(
        described_class.transfer!(
          source_account: source_account,
          destination_account: destination_account,
          amount: 100,
          description: "Test transfer"
        )
      ).to eq(created_operation)
    end

    it "delegates notification flag to builder" do
      source_account = ivan_debit
      destination_account = petr_debit
      created_operation = instance_double(described_class)

      expect(builder).to receive(:transfer!)
                           .with(
                             source_account: source_account,
                             destination_account: destination_account,
                             amount: 100,
                             description: "Test transfer",
                             notify: false
                           )
                           .and_return(created_operation)

      expect(
        described_class.transfer!(
          source_account: source_account,
          destination_account: destination_account,
          amount: 100,
          description: "Test transfer",
          notify: false
        )
      ).to eq(created_operation)
    end
  end

  describe ".deposit!" do
    it "delegates deposit creation to builder" do
      destination_account = ivan_debit
      created_operation = instance_double(described_class)

      expect(builder).to receive(:deposit!)
                           .with(
                             destination_account: destination_account,
                             amount: 100,
                             description: "Test deposit",
                             notify: true
                           )
                           .and_return(created_operation)

      expect(
        described_class.deposit!(
          destination_account: destination_account,
          amount: 100,
          description: "Test deposit"
        )
      ).to eq(created_operation)
    end
  end

  describe ".withdraw!" do
    it "delegates withdrawal creation to builder" do
      source_account = ivan_debit
      created_operation = instance_double(described_class)

      expect(builder).to receive(:withdraw!)
                           .with(
                             source_account: source_account,
                             amount: 100,
                             description: "Test withdrawal",
                             notify: true
                           )
                           .and_return(created_operation)

      expect(
        described_class.withdraw!(
          source_account: source_account,
          amount: 100,
          description: "Test withdrawal"
        )
      ).to eq(created_operation)
    end
  end

  describe ".bill_payment!" do
    it "delegates bill payment creation to builder" do
      bill = issued_bill
      source_account = petr_debit
      created_operation = instance_double(described_class)

      expect(builder).to receive(:bill_payment!)
                           .with(
                             bill: bill,
                             source_account: source_account,
                             notify: true
                           )
                           .and_return(created_operation)

      expect(
        described_class.bill_payment!(
          bill: bill,
          source_account: source_account
        )
      ).to eq(created_operation)
    end
  end

  describe "#human_operation_type" do
    it "returns localized type" do
      expect(transfer_to_petr.human_operation_type).to eq(I18n.t("activerecord.operation.types.transfer"))
    end
  end

  describe "#human_status" do
    it "returns localized status" do
      expect(transfer_to_petr.human_status).to eq(I18n.t("activerecord.operation.statuses.completed"))
    end
  end

  describe "validations" do
    it "does not allow the same source and destination account" do
      operation = transfer_to_petr.dup
      operation.destination_account = operation.source_account

      expect(operation).not_to be_valid
      expect(operation.errors).to be_of_kind(:destination_account, :same_as_source)
    end
  end
end
