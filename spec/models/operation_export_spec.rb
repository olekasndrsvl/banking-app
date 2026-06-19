require "rails_helper"

RSpec.describe OperationExport, type: :model do
  let(:ivan) { FactoryBot.create(:user, name: "Ivan Ivanov") }

  describe "defaults" do
    it "uses pending manual operations history export by default" do
      export = FactoryBot.create(:operation_export, user: ivan)

      expect(export).to be_pending
      expect(export).to be_manual
      expect(export).to be_operations_history
    end
  end

  describe "validations" do
    it "does not allow period end before period start" do
      export = described_class.new(
        user: ivan,
        period_from: Time.current,
        period_to: 1.day.ago
      )

      expect(export).not_to be_valid
      expect(export.errors[:period_to]).to include(I18n.t("activerecord.errors.models.operation_export.attributes.period_to.before_period_from"))
    end
  end

  describe "#human_status" do
    it "returns localized status" do
      export = described_class.new(status: :completed)

      expect(export.human_status).to eq(I18n.t("activerecord.operation_export.statuses.completed"))
    end
  end

  describe "#human_trigger_type" do
    it "returns localized trigger type" do
      export = described_class.new(trigger_type: :manual)

      expect(export.human_trigger_type).to eq(I18n.t("activerecord.operation_export.trigger_types.manual"))
    end
  end

  describe "#human_report_type" do
    it "returns localized report type" do
      export = described_class.new(report_type: :operations_history)

      expect(export.human_report_type).to eq(I18n.t("activerecord.operation_export.report_types.operations_history"))
    end
  end
end
