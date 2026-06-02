class User < ApplicationRecord
  STATUSES = %w[ active inactive ].freeze
  has_secure_password

  has_many :bank_accounts
  has_many :operation_exports, dependent: :destroy
  has_many :issued_bills, class_name: "Bill", foreign_key: :issuer_id
  has_many :received_bills, class_name: "Bill", foreign_key: :payer_id
  validates :status, inclusion: { in: STATUSES }
  before_validation :normalize_email, :normalize_phone
  before_validation :set_default_status

  scope :active, -> { where(status: "active") }

  validates :name, presence: true
  validates :email,
            presence: true,
            format: { with: URI::MailTo::EMAIL_REGEXP },
            uniqueness: { case_sensitive: false }

  validates :phone_number,
            presence: true,
            uniqueness: true,
            format: { with: /\A7\d{10}\z/ }

  validates :password, length: { minimum: 6 }, allow_nil: true

  def active?
    status == "active"
  end

  def human_status
    I18n.t("activerecord.user.statuses.#{status}")
  end

  private

  def set_default_status
    self.status ||= "active"
  end

  def normalize_email
    self.email = email.to_s.strip.downcase.presence
  end

  def normalize_phone
    self.phone_number = PhoneNormalizer.normalize(phone_number)
  end
end
