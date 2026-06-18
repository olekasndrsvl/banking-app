class ApplicationMailer < ActionMailer::Base
  default from: -> {
    email_address_with_name(
      ENV.fetch("MAIL_FROM", "no-reply@example.com"),
      ENV.fetch("MAIL_FROM_NAME", "FPI Bank")
    )
  }

  layout "mailer"
end
