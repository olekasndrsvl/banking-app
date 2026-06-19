require "rails_helper"

RSpec.describe Bill, type: :model do
  let(:ivan) { FactoryBot.create(:user, name: "Ivan Ivanov") }
  let(:petr) { FactoryBot.create(:user, name: "Petr Petrov") }
  let(:ivan_debit) { FactoryBot.create(:bank_account, user: ivan, account_type: "debit") }
  let(:ivan_savings) { FactoryBot.create(:bank_account, user: ivan, account_type: "savings") }
  let(:petr_debit) { FactoryBot.create(:bank_account, user: petr, account_type: "debit") }
  let(:issued_bill) do
    FactoryBot.create(:bill, issuer: ivan, payer: petr, destination_account: ivan_debit)
  end
  let(:paid_bill) do
    FactoryBot.create(
      :bill,
      issuer: petr,
      payer: ivan,
      destination_account: petr_debit,
      source_account_id: ivan_savings.id,
      status: "paid",
      paid_at: Time.current
    )
  end
  let(:revoked_bill) do
    FactoryBot.create(:bill, :revoked, issuer: ivan, payer: petr, destination_account: ivan_savings)
  end

  describe "validations" do
    it "requires associations" do
      bill = issued_bill

      %i[issuer payer destination_account].each do |association|
        bill.public_send("#{association}=", nil)

        expect(bill).not_to be_valid

        bill.reload
      end
    end

    it "requires amount, status and issue date" do
      bill = issued_bill

      %i[amount status issued_at].each do |attribute|
        bill.public_send("#{attribute}=", nil)

        expect(bill).not_to be_valid
        expect(bill.errors[attribute]).to be_present

        bill.reload
      end
    end

    it "does not allow unknown status" do
      bill = issued_bill
      bill.status = "unknown"

      expect(bill).not_to be_valid
    end

    it "requires a positive amount" do
      bill = issued_bill

      [ -1, 0 ].each do |amount|
        bill.amount = amount

        expect(bill).not_to be_valid
      end
    end
  end

  describe "#human_status" do
    it "returns localized status" do
      expect(issued_bill.human_status).to eq(I18n.t("activerecord.bill.statuses.issued"))
    end
  end

  describe "#payable_by?" do
    it "returns true for payer when bill is issued" do
      expect(issued_bill.payable_by?(petr)).to be(true)
    end

    it "returns false for issuer" do
      expect(issued_bill.payable_by?(ivan)).to be(false)
    end

    it "returns false without user" do
      expect(issued_bill.payable_by?(nil)).to be(false)
    end

    it "returns false when bill is paid or revoked" do
      expect(paid_bill.payable_by?(ivan)).to be(false)
      expect(revoked_bill.payable_by?(petr)).to be(false)
    end
  end

  describe "#editable_by?" do
    it "returns true for issuer when bill is issued" do
      expect(issued_bill.editable_by?(ivan)).to be(true)
    end

    it "returns false for payer" do
      expect(issued_bill.editable_by?(petr)).to be(false)
    end

    it "returns false without user" do
      expect(issued_bill.editable_by?(nil)).to be(false)
    end

    it "returns false when bill is paid or revoked" do
      expect(paid_bill.editable_by?(petr)).to be(false)
      expect(revoked_bill.editable_by?(ivan)).to be(false)
    end
  end

  describe "#revocable_by?" do
    it "returns true for issuer when bill is editable" do
      expect(issued_bill.revocable_by?(ivan)).to be(true)
    end

    it "returns false when bill is not editable" do
      expect(issued_bill.revocable_by?(petr)).to be(false)
      expect(paid_bill.revocable_by?(petr)).to be(false)
    end
  end

  describe "#overdue?" do
    it "returns true when issued bill due date is in the past" do
      bill = issued_bill
      bill.due_date = 1.day.ago

      expect(bill).to be_overdue
    end

    it "returns false without due date" do
      bill = issued_bill
      bill.due_date = nil

      expect(bill).not_to be_overdue
    end

    it "returns false when bill is not issued" do
      bill = paid_bill
      bill.due_date = 1.day.ago

      expect(bill).not_to be_overdue
    end
  end
end
