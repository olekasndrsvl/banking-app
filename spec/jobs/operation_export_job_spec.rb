require "rails_helper"

RSpec.describe OperationExportJob, type: :job do
  describe "#perform" do
    it "generates csv file and marks export as completed" do
      export = create_export

      described_class.perform_now(export.id)

      export.reload
      csv = export.file.download

      expect(export).to be_completed
      expect(export.completed_at).to be_present
      expect(export.file).to be_attached
      expect(csv.bytes.first(3)).to eq([ 0xEF, 0xBB, 0xBF ])
      expect(csv).to include(operations(:transfer_to_petr).description)
      expect(csv).to include(operations(:deposit_to_ivan).description)
      expect(csv).not_to include(operations(:withdrawal_from_petr).description)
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
    OperationExport.create!(
      user: users(:one),
      period_from: 1.day.ago.beginning_of_day,
      period_to: Time.current
    )
  end
end
