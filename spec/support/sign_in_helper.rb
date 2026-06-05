# frozen_string_literal: true

module SignInHelper
  def sign_in(user)
    post session_path, params: { email: user.email, password: "password" }
  end
end
