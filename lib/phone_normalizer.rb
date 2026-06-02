# frozen_string_literal: true

module PhoneNormalizer
  module_function

  def normalize(phone)
    digits = phone.to_s.gsub(/\D/, "")
    digits[0] = "7" if digits.start_with?("8")
    digits.presence
  end
end
