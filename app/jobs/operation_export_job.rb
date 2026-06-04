# frozen_string_literal: true

require "csv"
require "tempfile"

class OperationExportJob < ApplicationJob
  queue_as :default

  def perform(export_id)
    export = OperationExport.find(export_id)

    export.processing!
    update_status(export)

    Tempfile.create(%w[operations-export- .csv]) do |file|
      file.write("\xEF\xBB\xBF")

      csv = CSV.new(file)
      csv << csv_headers

      operations_for(export).find_each do |operation|
        csv << [
          operation.id,
          operation.amount,
          operation.human_operation_type,
          operation.source_account.account_number,
          operation.destination_account.account_number,
          operation.human_status,
          operation.performed_at.iso8601,
          operation.description
        ]
      end

      csv.flush
      file.rewind

      export.file.attach(
        io: file,
        filename: "operations-#{Time.current.strftime('%Y-%m-%d-%H-%M')}.csv",
        content_type: "text/csv"
      )
    end

    export.update!(status: :completed, completed_at: Time.current)
    update_status(export)
  rescue => e
    export&.update!(status: :failed, error_message: e.message)
    update_status(export)
    raise
  end

  private

  def update_status(export)
    export.broadcast_replace_to(
      [ export.user, :operation_exports ],
      partial: "operation_exports/operation_export",
      locals: { operation_export: export }
    )
  end

  def csv_headers
    %i[
      id
      amount
      operation_type
      source_account
      destination_account
      status
      performed_at
      description
    ].map { |key| I18n.t("operation_exports.csv.headers.#{key}") }
  end

  def operations_for(export)
    account_ids = export.user.bank_accounts.select(:id)

    Operation
      .includes(:source_account, :destination_account)
      .where(performed_at: export.period_from..export.period_to)
      .where(source_account_id: account_ids)
      .or(
        Operation
          .includes(:source_account, :destination_account)
          .where(performed_at: export.period_from..export.period_to)
          .where(destination_account_id: account_ids)
      )
      .order(performed_at: :desc, created_at: :desc)
  end
end
