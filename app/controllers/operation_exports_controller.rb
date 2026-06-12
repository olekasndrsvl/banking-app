# frozen_string_literal: true

class OperationExportsController < ApplicationController
  def index
    @operation_exports = operation_exports_for(page: page_params[:page])
  end

  def create
    @operation_export = current_user.operation_exports.create!(operation_export_attributes)
    @operation_exports = operation_exports_for(page: 1)

    OperationExportJob.perform_later(@operation_export.id)
    respond_to do |format|
      format.turbo_stream { flash.now[:notice] = t(".success") }
      format.html { redirect_to operation_exports_path, notice: t(".success") }
    end
  rescue ActiveRecord::RecordInvalid => e
    redirect_to operation_exports_path, alert: e.record.errors.full_messages.to_sentence
  end

  def show
    export = current_user.operation_exports.find(params.require(:id))

    unless export.completed? && export.file.attached?
      redirect_to operation_exports_path, alert: t(".not_ready")
      return
    end

    send_data export.file.download,
              filename: export.file.filename.to_s,
              type: export.file.content_type || "text/csv",
              disposition: "attachment"
  end

  private

  def operation_export_attributes
    {
      status: :pending,
      trigger_type: :manual,
      report_type: :operations_history,
      period_from: period_from,
      period_to: period_to
    }
  end

  def operation_exports_for(page:)
    current_user
      .operation_exports
      .includes(:file_attachment)
      .order(created_at: :desc)
      .page(page)
      .per(operation_exports_per_page)
  end

  def page_params
    params.permit(:page)
  end

  def operation_exports_per_page
    Rails.configuration.x.pagination.operation_exports_per_page
  end

  def period_from
    parsed_date(:period_from)&.beginning_of_day || 30.days.ago.beginning_of_day
  end

  def period_to
    parsed_date(:period_to)&.end_of_day || Time.current
  end

  def parsed_date(key)
    return if params[key].blank?

    Date.iso8601(params[key])
  rescue ArgumentError
    nil
  end
end
