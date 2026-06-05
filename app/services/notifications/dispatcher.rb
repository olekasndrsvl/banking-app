# frozen_string_literal: true

module Notifications
  class Dispatcher
    def self.call(event:, payload:)
      new(event:, payload:).call
    end

    def initialize(event:, payload:)
      @event = event
      @payload = payload
    end

    def call
      case event
      when "operation_created"
        OperationCreated.call(payload)
      else
        Rails.logger.warn("Unknown notification event: #{event}")
      end
    end

    private

    attr_reader :event, :payload
  end
end
