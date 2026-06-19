require "rails_helper"

RSpec.describe BankAccount, type: :model do
  let(:ivan) { FactoryBot.create(:user, name: "Ivan Ivanov") }
  let(:petr) { FactoryBot.create(:user, name: "Petr Petrov") }
  let(:anna) { FactoryBot.create(:user, :inactive, name: "Anna Smirnova") }
  let(:ivan_debit) { FactoryBot.create(:bank_account, user: ivan, account_type: "debit") }
  let(:petr_savings) { FactoryBot.create(:bank_account, :inactive, user: petr, account_type: "savings") }
  let(:anna_debit) { FactoryBot.create(:bank_account, user: anna, account_type: "debit") }
  let(:system_account) { FactoryBot.create(:bank_account, :system) }

  describe "callbacks" do
    let(:account_type) { "debit" }
    let(:account) { FactoryBot.create(:bank_account, user: ivan, account_type: account_type) }

    it "sets default status on create" do
      expect(account.status).to eq("active")
    end

    it "generates account number on create" do
      expect(account.account_number).to match(/\A40817\d{15}\z/)
    end

    context "with a savings account" do
      let(:account_type) { "savings" }

      it "initializes balance on create" do
        expect(account.balance).to eq(0)
      end
    end
  end

  describe "validations" do
    it "does not allow unknown account type" do
      account = ivan.bank_accounts.build(account_type: "unknown")

      expect(account).not_to be_valid
    end

    it "does not allow unknown status" do
      account = ivan_debit
      account.status = "blocked"

      expect(account).not_to be_valid
    end

    it "allows user account types for regular account" do
      (described_class.account_types.keys - [ described_class::SYSTEM_ACCOUNT_TYPE ]).each do |account_type|
        account = ivan.bank_accounts.build(account_type: account_type)

        expect(account).to be_valid
      end
    end

    it "does not allow system type for regular account" do
      account = ivan.bank_accounts.build(account_type: "system")

      expect(account).not_to be_valid
    end

    it "allows system type for system account" do
      expect(system_account).to be_valid
    end

    it "does not allow negative balance" do
      account = ivan_debit
      account.balance = -1

      expect(account).not_to be_valid
    end

    it "does not allow duplicate account number" do
      existing_account = ivan_debit
      account = petr.bank_accounts.build(
        account_type: "debit",
        account_number: existing_account.account_number
      )

      expect(account).not_to be_valid
      expect(account.errors).to be_of_kind(:account_number, :taken)
    end
  end

  describe ".active" do
    it "returns only active accounts" do
      accounts = described_class.active

      expect(accounts).to include(ivan_debit)
      expect(accounts).not_to include(petr_savings)
    end
  end

  describe ".non_system" do
    it "excludes system account" do
      accounts = described_class.non_system

      expect(accounts).to include(ivan_debit)
      expect(accounts).to include(anna_debit)
      expect(accounts).not_to include(system_account)
    end
  end

  describe ".active_non_system" do
    it "returns only active non-system accounts" do
      accounts = described_class.active_non_system

      expect(accounts).to include(ivan_debit)
      expect(accounts).not_to include(petr_savings)
      expect(accounts).not_to include(system_account)
    end
  end

  describe ".system_account!" do
    it "returns existing system account" do
      existing_account = system_account

      expect { @account = described_class.system_account! }.not_to change(described_class, :count)

      expect(@account).to eq(existing_account)
    end
  end

  describe "#active?" do
    it "checks status" do
      expect(ivan_debit).to be_active
      expect(petr_savings).not_to be_active
    end
  end

  describe "#system?" do
    it "checks account number" do
      expect(system_account).to be_system
      expect(ivan_debit).not_to be_system
    end
  end

  describe "#human_status" do
    it "returns localized status" do
      expect(ivan_debit.human_status).to eq(I18n.t("activerecord.bank_account.statuses.active"))
    end
  end
end
