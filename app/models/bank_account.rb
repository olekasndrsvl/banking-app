class BankAccount < ApplicationRecord
  paginates_per 9
  SYSTEM_ACCOUNT_NUMBER = "SYSTEM_CASH"
  SYSTEM_USER_EMAIL = "system@example.com"
  SYSTEM_USER_PHONE = "70000000000"
  SYSTEM_INITIAL_BALANCE = 10_000_000
  SYSTEM_ACCOUNT_TYPE = "system"

  enum :account_type, {
    debit: "debit",
    savings: "savings",
    system: "system"
  }, prefix: true, validate: true

  enum :status, {
    active: "active",
    inactive: "inactive"
  }, validate: true

  belongs_to :user
  has_many :outgoing_operations, class_name: "Operation", foreign_key: :source_account_id
  has_many :incoming_operations, class_name: "Operation", foreign_key: :destination_account_id
  before_validation :set_default_status, :set_account_number, on: :create
  before_create :init_balance
  validates :account_number, presence: true, uniqueness: true
  validates :balance, numericality: { greater_than_or_equal_to: 0 }
  validate :account_type_allowed_for_account

  scope :non_system, -> { where.not(account_number: SYSTEM_ACCOUNT_NUMBER) }
  scope :active_non_system, -> { active.non_system }

  def self.system_account!
    find_or_create_by!(account_number: SYSTEM_ACCOUNT_NUMBER) do |account|
      account.user = system_user!
      account.account_type = SYSTEM_ACCOUNT_TYPE
      account.balance = SYSTEM_INITIAL_BALANCE
      account.status = "active"
    end
  end

  def human_status
    I18n.t("activerecord.bank_account.statuses.#{status}")
  end

  def system?
    account_number == SYSTEM_ACCOUNT_NUMBER
  end

  def allowed_account_types
    return [ SYSTEM_ACCOUNT_TYPE ] if system?

    self.class.account_types.keys - [ SYSTEM_ACCOUNT_TYPE ]
  end

  private

  def account_type_allowed_for_account
    return if allowed_account_types.include?(account_type)

    errors.add(:account_type, :inclusion)
  end

  def self.system_user!
    User.find_or_create_by!(email: SYSTEM_USER_EMAIL) do |user|
      user.name = "System"
      user.address = "Internal"
      user.phone_number = SYSTEM_USER_PHONE
      user.password = SecureRandom.hex(16)
      user.status = "active" if user.respond_to?(:status=)
    end
  end

  def init_balance
    self.balance ||= 0
  end

  def set_default_status
    self.status ||= "active"
  end

  def set_account_number
    return if account_number.present?

    self.account_number = generate_account_number
  end

  def generate_account_number
    10.times do
      number = "40817#{SecureRandom.random_number(10**15).to_s.rjust(15, "0")}"
      return number unless self.class.exists?(account_number: number)
    end
    raise I18n.t("errors.messages.unique_number")
  end
end
