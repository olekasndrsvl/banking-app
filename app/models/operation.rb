class Operation < ApplicationRecord
  paginates_per 10
  enum :operation_type, {
    transfer: "transfer",
    withdrawal: "withdrawal",
    deposit: "deposit",
    bill_payment: "bill_payment"
  }, validate: true

  enum :status, {
    completed: "completed"
  }, validate: true

  belongs_to :source_account, class_name: "BankAccount"
  belongs_to :destination_account, class_name: "BankAccount"
  belongs_to :bill, optional: true
  validates :amount, numericality: { greater_than: 0 }
  validate :accounts_must_be_different

  def human_operation_type
    I18n.t("activerecord.operation.types.#{operation_type}")
  end

  def human_status
    I18n.t("activerecord.operation.statuses.#{status}")
  end

  def self.transfer!(source_account:, destination_account:, amount:, description: nil, notify: true)
    Operations::Builder.transfer!(
      source_account: source_account,
      destination_account: destination_account,
      amount: amount,
      description: description,
      notify: notify
    )
  end

  def self.bill_payment!(bill:, source_account:, notify: true)
    Operations::Builder.bill_payment!(
      bill: bill,
      source_account: source_account,
      notify: notify
    )
  end

  def self.deposit!(destination_account:, amount:, description: nil, notify: true)
    Operations::Builder.deposit!(
      destination_account: destination_account,
      amount: amount,
      description: description,
      notify: notify
    )
  end

  def self.withdraw!(source_account:, amount:, description: nil, notify: true)
    Operations::Builder.withdraw!(
      source_account: source_account,
      amount: amount,
      description: description,
      notify: notify
    )
  end

  private

  def accounts_must_be_different
    return if source_account_id.blank? || destination_account_id.blank?
    return if source_account_id != destination_account_id

    errors.add(:destination_account, :same_as_source)
  end
end
