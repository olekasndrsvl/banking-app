require "rails_helper"

RSpec.describe BankAccount, type: :model do
  describe "callbacks" do
    it "sets default status on create" do
      account = users(:one).bank_accounts.create!(account_type: "debit")

      expect(account.status).to eq("active")
    end

    it "generates account number on create" do
      account = users(:one).bank_accounts.create!(account_type: "debit")

      expect(account.account_number).to match(/\A40817\d{15}\z/)
    end

    it "initializes balance on create" do
      account = users(:one).bank_accounts.create!(account_type: "savings")

      expect(account.balance).to eq(0)
    end
  end

  describe "validations" do
    it "does not allow unknown account type" do
      account = users(:one).bank_accounts.build(account_type: "unknown")

      expect(account).not_to be_valid
    end

    it "does not allow unknown status" do
      account = bank_accounts(:ivan_debit)
      account.status = "blocked"

      expect(account).not_to be_valid
    end

    it "allows user account types for regular account" do
      (described_class.account_types.keys - [ described_class::SYSTEM_ACCOUNT_TYPE ]).each do |account_type|
        account = users(:one).bank_accounts.build(account_type: account_type)

        expect(account).to be_valid
      end
    end

    it "does not allow system type for regular account" do
      account = users(:one).bank_accounts.build(account_type: "system")

      expect(account).not_to be_valid
    end

    it "allows system type for system account" do
      expect(bank_accounts(:system)).to be_valid
    end

    it "does not allow negative balance" do
      account = bank_accounts(:ivan_debit)
      account.balance = -1

      expect(account).not_to be_valid
    end

    it "does not allow duplicate account number" do
      existing_account = bank_accounts(:ivan_debit)
      account = users(:two).bank_accounts.build(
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

      expect(accounts).to include(bank_accounts(:ivan_debit))
      expect(accounts).not_to include(bank_accounts(:petr_savings))
    end
  end

  describe ".non_system" do
    it "excludes system account" do
      accounts = described_class.non_system

      expect(accounts).to include(bank_accounts(:ivan_debit))
      expect(accounts).to include(bank_accounts(:anna_debit))
      expect(accounts).not_to include(bank_accounts(:system))
    end
  end

  describe ".active_non_system" do
    it "returns only active non-system accounts" do
      accounts = described_class.active_non_system

      expect(accounts).to include(bank_accounts(:ivan_debit))
      expect(accounts).not_to include(bank_accounts(:petr_savings))
      expect(accounts).not_to include(bank_accounts(:system))
    end
  end

  describe ".system_account!" do
    it "returns existing system account" do
      expect { @account = described_class.system_account! }.not_to change(described_class, :count)

      expect(@account).to eq(bank_accounts(:system))
    end
  end

  describe "#active?" do
    it "checks status" do
      expect(bank_accounts(:ivan_debit)).to be_active
      expect(bank_accounts(:petr_savings)).not_to be_active
    end
  end

  describe "#system?" do
    it "checks account number" do
      expect(bank_accounts(:system)).to be_system
      expect(bank_accounts(:ivan_debit)).not_to be_system
    end
  end

  describe "#human_status" do
    it "returns localized status" do
      expect(bank_accounts(:ivan_debit).human_status).to eq(I18n.t("activerecord.bank_account.statuses.active"))
    end
  end
end
