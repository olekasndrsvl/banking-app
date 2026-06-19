require "rails_helper"

RSpec.describe OperationExportJob, type: :job do
  let(:ivan) { FactoryBot.create(:user, name: "Ivan Ivanov") }
  let(:petr) { FactoryBot.create(:user, name: "Petr Petrov") }
  let(:system_account) { FactoryBot.create(:bank_account, :system) }
  let(:ivan_debit) { FactoryBot.create(:bank_account, user: ivan, account_type: "debit") }
  let(:petr_debit) { FactoryBot.create(:bank_account, user: petr, account_type: "debit") }
  let(:transfer_to_petr) do
    FactoryBot.create(
      :operation,
      source_account: ivan_debit,
      destination_account: petr_debit,
      description: "Test transfer",
      performed_at: 3.hours.ago
    )
  end
  let(:deposit_to_ivan) do
    FactoryBot.create(
      :operation,
      :deposit,
      source_account: system_account,
      destination_account: ivan_debit,
      description: "ATM deposit",
      performed_at: 1.hour.ago
    )
  end
  let(:withdrawal_from_petr) do
    FactoryBot.create(
      :operation,
      :withdrawal,
      source_account: petr_debit,
      destination_account: system_account,
      description: "Cash withdrawal",
      performed_at: 2.days.ago
    )
  end

  describe "#perform" do
    it "generates csv file and marks export as completed" do
      included_transfer = transfer_to_petr
      included_deposit = deposit_to_ivan
      excluded_withdrawal = withdrawal_from_petr
      export = create_export

      described_class.perform_now(export.id)

      export.reload
      csv = export.file.download

      expect(export).to be_completed
      expect(export.completed_at).to be_present
      expect(export.file).to be_attached
      expect(csv.bytes.first(3)).to eq([ 0xEF, 0xBB, 0xBF ])
      expect(csv).to include(included_transfer.description)
      expect(csv).to include(included_deposit.description)
      expect(csv).not_to include(excluded_withdrawal.description)
    end

    it "marks export as failed when generation raises" do
      export = create_export
      job = described_class.new

      allow(job).to receive(:operations_for).and_raise(StandardError, "boom")

      expect do
        job.perform(export.id)
      end.to raise_error(StandardError, "boom")

      expect(export.reload).to be_failed
      expect(export.error_message).to eq("boom")
    end
  end

  def create_export
    FactoryBot.create(
      :operation_export,
      user: ivan,
      period_from: 1.day.ago.beginning_of_day,
      period_to: Time.current
    )
  end
end
