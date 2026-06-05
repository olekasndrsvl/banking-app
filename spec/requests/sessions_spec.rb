require "rails_helper"

RSpec.describe "Sessions", type: :request do
  describe "GET /sign_in/new" do
    it "renders sign in form for guest" do
      get new_session_path

      expect(response).to have_http_status(:ok)
    end

    it "redirects authenticated user" do
      sign_in(users(:one))

      get new_session_path

      expect(response).to redirect_to(bank_accounts_path)
    end
  end

  describe "POST /sign_in" do
    it "signs in active user with valid params" do
      post session_path, params: { email: users(:one).email, password: "password" }

      expect(response).to redirect_to(bank_accounts_path)
    end

    it "renders form with unknown email" do
      post session_path, params: { email: "unknown@example.com", password: "password" }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(flash[:alert]).to eq(I18n.t("sessions.create.invalid_credentials"))
    end

    it "renders form with wrong password" do
      post session_path, params: { email: users(:one).email, password: "wrong-password" }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(flash[:alert]).to eq(I18n.t("sessions.create.invalid_credentials"))
    end

    it "renders form with blank params" do
      post session_path, params: { email: "", password: "" }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(flash[:alert]).to eq(I18n.t("sessions.create.invalid_credentials"))
    end

    it "renders form for inactive user" do
      post session_path, params: { email: users(:three).email, password: "password" }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(flash[:alert]).to eq(I18n.t("sessions.create.inactive_account"))
    end

    it "does not authenticate user with invalid params" do
      post session_path, params: { email: users(:one).email, password: "wrong-password" }

      get user_path(users(:one))

      expect(response).to redirect_to(new_session_path)
    end
  end

  describe "DELETE /sign_in" do
    it "signs user out" do
      sign_in(users(:one))

      delete session_path
      get user_path(users(:one))

      expect(response).to redirect_to(new_session_path)
    end
  end
end
