module OperationsHelper
  def operation_incoming?(operation, bank_account)
    operation.destination_account_id == bank_account.id
  end

  def operation_amount_class(operation, bank_account)
    operation_incoming?(operation, bank_account) ? "text-success" : "text-danger"
  end

  def operation_direction_badge_class(operation, bank_account)
    operation_incoming?(operation, bank_account) ? "bg-success" : "bg-danger"
  end

  def operation_direction(operation, bank_account, incoming_key: "operations.directions.incoming",
                          outgoing_key: "operations.directions.outgoing")
    key = operation_incoming?(operation, bank_account) ? incoming_key : outgoing_key

    t(key)
  end

  def bank_account_operation_direction(operation, bank_account)
    operation_direction(
      operation,
      bank_account,
      incoming_key: "bank_accounts.show.incoming_operation",
      outgoing_key: "bank_accounts.show.outgoing_operation"
    )
  end

  def operation_signed_amount(operation, bank_account)
    "#{operation_amount_prefix(operation, bank_account)}#{number_to_currency(operation.amount, unit: t("currency.unit"))}"
  end

  def operation_counterparty(operation, bank_account)
    operation_incoming?(operation, bank_account) ? operation.source_account : operation.destination_account
  end

  private

  def operation_amount_prefix(operation, bank_account)
    operation_incoming?(operation, bank_account) ? "+" : "-"
  end
end
