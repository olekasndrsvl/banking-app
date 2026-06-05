# frozen_string_literal: true

class NotificationMailer < ApplicationMailer
  def operation_created
    @user = params.fetch(:user)
    @operation = params.fetch(:operation)

    mail(
      to: @user.email,
      subject: t(".subject")
    )
  end
end
