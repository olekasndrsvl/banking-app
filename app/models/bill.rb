class Bill < ApplicationRecord
  paginates_per 3
  enum :status, {
    paid: "paid",
    issued: "issued",
    revoked: "revoked"
  }, validate: true

  belongs_to :issuer, class_name: "User"
  belongs_to :payer, class_name: "User"
  belongs_to :destination_account, class_name: "BankAccount"
  has_one :payment_operation, class_name: "Operation"

  validates :amount, :status, :issued_at, presence: true
  validates :amount, numericality: { greater_than: 0 }

  def human_status
    I18n.t("activerecord.bill.statuses.#{status}")
  end

  def payable_by?(user)
    user.present? && payer_id == user.id && status == "issued"
  end

  def editable_by?(user)
    user.present? && issuer_id == user.id && status == "issued"
  end

  def revocable_by?(user)
    editable_by?(user)
  end

  def overdue?
    due_date.present? && status == "issued" && due_date.past?
  end
end
