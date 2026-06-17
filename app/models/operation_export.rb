class OperationExport < ApplicationRecord
  paginates_per 10
  belongs_to :user
  has_one_attached :file

  enum :status, {
    pending: "pending",
    processing: "processing",
    completed: "completed",
    failed: "failed"
  }

  enum :trigger_type, {
    manual: "manual",
    scheduled: "scheduled"
  }

  enum :report_type, {
    operations_history: "operations_history"
  }

  validates :status, :trigger_type, :report_type, presence: true
  validate :period_to_not_before_period_from

  def human_status
    I18n.t("activerecord.operation_export.statuses.#{status}")
  end

  def human_trigger_type
    I18n.t("activerecord.operation_export.trigger_types.#{trigger_type}")
  end

  def human_report_type
    I18n.t("activerecord.operation_export.report_types.#{report_type}")
  end

  private

  def period_to_not_before_period_from
    return if period_from.blank? || period_to.blank?
    return if period_to >= period_from

    errors.add(:period_to, :before_period_from)
  end
end
