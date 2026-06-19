require "rails_helper"

RSpec.describe Bill, type: :model do
  describe "validations" do
    it "requires associations" do
      bill = bills(:issued_bill)

      %i[issuer payer destination_account].each do |association|
        bill.public_send("#{association}=", nil)

        expect(bill).not_to be_valid

        bill.reload
      end
    end

    it "requires amount, status and issue date" do
      bill = bills(:issued_bill)

      %i[amount status issued_at].each do |attribute|
        bill.public_send("#{attribute}=", nil)

        expect(bill).not_to be_valid
        expect(bill.errors[attribute]).to be_present

        bill.reload
      end
    end

    it "does not allow unknown status" do
      bill = bills(:issued_bill)
      bill.status = "unknown"

      expect(bill).not_to be_valid
    end

    it "requires a positive amount" do
      bill = bills(:issued_bill)

      [ -1, 0 ].each do |amount|
        bill.amount = amount

        expect(bill).not_to be_valid
      end
    end
  end

  describe "#human_status" do
    it "returns localized status" do
      expect(bills(:issued_bill).human_status).to eq(I18n.t("activerecord.bill.statuses.issued"))
    end
  end

  describe "#payable_by?" do
    it "returns true for payer when bill is issued" do
      expect(bills(:issued_bill).payable_by?(users(:two))).to be(true)
    end

    it "returns false for issuer" do
      expect(bills(:issued_bill).payable_by?(users(:one))).to be(false)
    end

    it "returns false without user" do
      expect(bills(:issued_bill).payable_by?(nil)).to be(false)
    end

    it "returns false when bill is paid or revoked" do
      expect(bills(:paid_bill).payable_by?(users(:one))).to be(false)
      expect(bills(:revoked_bill).payable_by?(users(:two))).to be(false)
    end
  end

  describe "#editable_by?" do
    it "returns true for issuer when bill is issued" do
      expect(bills(:issued_bill).editable_by?(users(:one))).to be(true)
    end

    it "returns false for payer" do
      expect(bills(:issued_bill).editable_by?(users(:two))).to be(false)
    end

    it "returns false without user" do
      expect(bills(:issued_bill).editable_by?(nil)).to be(false)
    end

    it "returns false when bill is paid or revoked" do
      expect(bills(:paid_bill).editable_by?(users(:two))).to be(false)
      expect(bills(:revoked_bill).editable_by?(users(:one))).to be(false)
    end
  end

  describe "#revocable_by?" do
    it "returns true for issuer when bill is editable" do
      expect(bills(:issued_bill).revocable_by?(users(:one))).to be(true)
    end

    it "returns false when bill is not editable" do
      expect(bills(:issued_bill).revocable_by?(users(:two))).to be(false)
      expect(bills(:paid_bill).revocable_by?(users(:two))).to be(false)
    end
  end

  describe "#overdue?" do
    it "returns true when issued bill due date is in the past" do
      bill = bills(:issued_bill)
      bill.due_date = 1.day.ago

      expect(bill).to be_overdue
    end

    it "returns false without due date" do
      bill = bills(:issued_bill)
      bill.due_date = nil

      expect(bill).not_to be_overdue
    end

    it "returns false when bill is not issued" do
      bill = bills(:paid_bill)
      bill.due_date = 1.day.ago

      expect(bill).not_to be_overdue
    end
  end
end
