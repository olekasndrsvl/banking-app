module Operations
  class Builder
    def self.transfer!(source_account:, destination_account:, amount:, description: nil, notify: true)
      new(
        operation_type: "transfer",
        source_account: source_account,
        destination_account: destination_account,
        amount: amount,
        description: description,
        notify: notify
      ).transfer!
    end

    def self.bill_payment!(bill:, source_account:, notify: true)
      new(
        operation_type: "bill_payment",
        source_account: source_account,
        destination_account: bill.destination_account,
        amount: bill.amount,
        description: I18n.t("operations.bill_payment.description", number: bill.id),
        bill: bill,
        notify: notify
      ).bill_payment!
    end

    def self.deposit!(destination_account:, amount:, description: nil, notify: true)
      new(
        operation_type: "deposit",
        source_account: BankAccount.system_account!,
        destination_account: destination_account,
        amount: amount,
        description: description,
        notify: notify
      ).deposit!
    end

    def self.withdraw!(source_account:, amount:, description: nil, notify: true)
      new(
        operation_type: "withdrawal",
        source_account: source_account,
        destination_account: BankAccount.system_account!,
        amount: amount,
        description: description,
        notify: notify
      ).withdraw!
    end

    def initialize(operation_type:, source_account:, destination_account:, amount:, description:, bill: nil, notify: true)
      @operation_type = operation_type
      @source_account = source_account
      @destination_account = destination_account
      @amount = amount.to_d
      @description = description
      @bill = bill
      @notify = notify
    end

    def transfer!
      create!
    end

    def bill_payment!
      create!
    end

    def deposit!
      create!
    end

    def withdraw!
      create!
    end

    private

    attr_reader :operation_type, :source_account, :destination_account, :amount, :description, :bill, :notify

    def create!
      operation = Operation.transaction do
        lock_accounts!
        operation = build_operation

        validate_active_accounts!(operation, source_account, destination_account)
        validate_sufficient_funds!(operation, source_account)
        validate_payable_bill!(operation)

        operation.save!
        source_account.update!(balance: source_account.balance - amount)
        destination_account.update!(balance: destination_account.balance + amount)

        mark_bill_as_paid!(operation) if bill_payment?
        operation
      end

      if notify
        [ operation.source_account, operation.destination_account ].uniq(&:id).each do |bank_account|
          broadcast_account_update(bank_account)
        end
      end
      notify_operation_created(operation) if notify
      operation
    end

    def lock_accounts!
      source_account.lock!
      destination_account.lock!
    end

    def build_operation
      Operation.new(
        operation_type: operation_type,
        source_account: source_account,
        destination_account: destination_account,
        bill: bill,
        amount: amount,
        description: description,
        performed_at: Time.current,
        status: "completed"
      )
    end

    def notify_operation_created(operation)
      NotifyJob.perform_later(
        event: "operation_created",
        payload: {
          operation_id: operation.id,
          operation_type: operation.operation_type,
          amount: operation.amount.to_s,
          status: operation.status,
          source_account_id: operation.source_account_id,
          destination_account_id: operation.destination_account_id,
          bill_id: operation.bill_id,
          performed_at: operation.performed_at&.iso8601
        }
      )
    end

    def validate_active_accounts!(operation, *accounts)
      unless accounts.all?(&:active?)
        operation.errors.add(:base, :inactive_account)
        raise ActiveRecord::RecordInvalid, operation
      end
    end

    def validate_sufficient_funds!(operation, account)
      if account.balance < amount
        operation.errors.add(:amount, :insufficient_funds)
        raise ActiveRecord::RecordInvalid, operation
      end
    end

    def bill_payment?
      operation_type == "bill_payment" && bill.present?
    end

    def mark_bill_as_paid!(operation)
      bill.update!(
        source_account_id: source_account.id,
        status: "paid",
        paid_at: Time.current)
    end

    def validate_payable_bill!(operation)
      return unless bill_payment?

      unless bill.status == "issued"
        operation.errors.add(:base, :bill_not_payable)
        raise ActiveRecord::RecordInvalid, operation
      end

      unless bill.payer_id == source_account.user_id
        operation.errors.add(:base, :bill_wrong_payer)
        raise ActiveRecord::RecordInvalid, operation
      end
    end

    def broadcast_account_update(bank_account)
      return if bank_account.system?

      bank_account.reload
      operations = Operation
                     .where(source_account: bank_account)
                     .or(Operation.where(destination_account: bank_account))
                     .includes(:source_account, :destination_account)
                     .order(performed_at: :desc, created_at: :desc)
                     .limit(5)

      Turbo::StreamsChannel.broadcast_update_to(
        bank_account,
        target: ActionView::RecordIdentifier.dom_id(bank_account, :summary),
        partial: "bank_accounts/summary",
        locals: { bank_account: bank_account }
      )

      Turbo::StreamsChannel.broadcast_update_to(
        bank_account,
        target: ActionView::RecordIdentifier.dom_id(bank_account, :operations_history),
        partial: "bank_accounts/operations_history",
        locals: { bank_account: bank_account, operations: operations }
      )

      BankAccounts::Broadcaster.broadcast_index_update_for(bank_account.user)
    end
  end
end
