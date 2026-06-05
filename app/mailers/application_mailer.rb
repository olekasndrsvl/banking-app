class ApplicationMailer < ActionMailer::Base
  default from: -> {
    email_address_with_name(
      ENV.fetch("MAIL_FROM", "no-reply@example.com"),
      ENV.fetch("MAIL_FROM_NAME", "MyBank")
    )
  }

  layout "mailer"
end
