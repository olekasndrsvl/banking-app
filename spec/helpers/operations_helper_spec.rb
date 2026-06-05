require "rails_helper"

RSpec.describe OperationsHelper, type: :helper do
  describe "#operation_incoming?" do
    it "checks destination account" do
      operation = operations(:transfer_to_ivan)

      expect(helper.operation_incoming?(operation, bank_accounts(:ivan_savings))).to be(true)
      expect(helper.operation_incoming?(operation, bank_accounts(:petr_debit))).to be(false)
    end
  end

  describe "#operation_amount_class" do
    it "depends on direction" do
      operation = operations(:transfer_to_ivan)

      expect(helper.operation_amount_class(operation, bank_accounts(:ivan_savings))).to eq("text-success")
      expect(helper.operation_amount_class(operation, bank_accounts(:petr_debit))).to eq("text-danger")
    end
  end

  describe "#operation_direction_badge_class" do
    it "depends on direction" do
      operation = operations(:transfer_to_ivan)

      expect(helper.operation_direction_badge_class(operation, bank_accounts(:ivan_savings))).to eq("bg-success")
      expect(helper.operation_direction_badge_class(operation, bank_accounts(:petr_debit))).to eq("bg-danger")
    end
  end

  describe "#operation_direction" do
    it "returns localized direction" do
      operation = operations(:transfer_to_ivan)

      expect(helper.operation_direction(operation, bank_accounts(:ivan_savings)))
        .to eq(I18n.t("operations.directions.incoming"))
      expect(helper.operation_direction(operation, bank_accounts(:petr_debit)))
        .to eq(I18n.t("operations.directions.outgoing"))
    end
  end

  describe "#bank_account_operation_direction" do
    it "returns localized bank account operation direction" do
      operation = operations(:transfer_to_ivan)

      expect(helper.bank_account_operation_direction(operation, bank_accounts(:ivan_savings)))
        .to eq(I18n.t("bank_accounts.show.incoming_operation"))
      expect(helper.bank_account_operation_direction(operation, bank_accounts(:petr_debit)))
        .to eq(I18n.t("bank_accounts.show.outgoing_operation"))
    end
  end

  describe "#operation_signed_amount" do
    it "adds direction prefix" do
      operation = operations(:transfer_to_ivan)

      expect(helper.operation_signed_amount(operation, bank_accounts(:ivan_savings))).to start_with("+")
      expect(helper.operation_signed_amount(operation, bank_accounts(:petr_debit))).to start_with("-")
    end
  end

  describe "#operation_counterparty" do
    it "returns opposite account" do
      operation = operations(:transfer_to_ivan)

      expect(helper.operation_counterparty(operation, bank_accounts(:ivan_savings))).to eq(bank_accounts(:petr_debit))
      expect(helper.operation_counterparty(operation, bank_accounts(:petr_debit))).to eq(bank_accounts(:ivan_savings))
    end
  end
end
