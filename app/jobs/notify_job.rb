class NotifyJob < ApplicationJob
  queue_as :default

  def perform(event:, payload:)
    Notifications::Dispatcher.call(event: event, payload: payload)
  end
end
