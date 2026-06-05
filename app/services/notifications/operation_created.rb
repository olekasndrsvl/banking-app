# frozen_string_literal: true

module Notifications
  class OperationCreated
    def self.call(payload)
      new(payload).call
    end

    def initialize(payload)
      @payload = payload
    end

    def call
      recipients.each do |user|
        NotificationMailer
          .with(user: user, operation: operation)
          .operation_created
          .deliver_now
      end
    end

    private

    attr_reader :payload

    def operation
      @operation ||= Operation
                       .includes(source_account: :user, destination_account: :user)
                       .find(payload.fetch(:operation_id))
    end

    def recipients
      [
        operation.source_account.user,
        operation.destination_account.user
      ].compact.uniq.select(&:active?).reject do |user|
        user.email == BankAccount::SYSTEM_USER_EMAIL
      end
    end
  end
end
