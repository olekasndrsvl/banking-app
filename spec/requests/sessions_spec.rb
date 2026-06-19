require "rails_helper"

RSpec.describe "Sessions", type: :request do
  let(:ivan) do
    FactoryBot.create(:user, name: "Ivan Ivanov", email: "ivan@example.com", phone_number: "79000000001")
  end
  let(:anna) do
    FactoryBot.create(
      :user,
      :inactive,
      name: "Anna Smirnova",
      email: "anna@example.com",
      phone_number: "79000000003"
    )
  end

  describe "GET /sign_in/new" do
    it "renders sign in form for guest" do
      get new_session_path

      expect(response).to have_http_status(:ok)
    end

    context "when user is authenticated" do
      before { sign_in(ivan) }

      it "redirects to bank accounts" do
        get new_session_path

        expect(response).to redirect_to(bank_accounts_path)
      end
    end
  end

  describe "POST /sign_in" do
    it "signs in active user with valid params" do
      post session_path, params: { email: ivan.email, password: "password" }

      expect(response).to redirect_to(bank_accounts_path)
    end

    it "renders form with unknown email" do
      post session_path, params: { email: "unknown@example.com", password: "password" }

      expect(response).to have_http_status(:unprocessable_content)
      expect(flash[:alert]).to eq(I18n.t("sessions.create.invalid_credentials"))
    end

    it "renders form with wrong password" do
      post session_path, params: { email: ivan.email, password: "wrong-password" }

      expect(response).to have_http_status(:unprocessable_content)
      expect(flash[:alert]).to eq(I18n.t("sessions.create.invalid_credentials"))
    end

    it "renders form with blank params" do
      post session_path, params: { email: "", password: "" }

      expect(response).to have_http_status(:unprocessable_content)
      expect(flash[:alert]).to eq(I18n.t("sessions.create.invalid_credentials"))
    end

    it "renders form for inactive user" do
      post session_path, params: { email: anna.email, password: "password" }

      expect(response).to have_http_status(:unprocessable_content)
      expect(flash[:alert]).to eq(I18n.t("sessions.create.inactive_account"))
    end

    it "does not authenticate user with invalid params" do
      post session_path, params: { email: ivan.email, password: "wrong-password" }

      get user_path(ivan)

      expect(response).to redirect_to(new_session_path)
    end
  end

  describe "DELETE /sign_in" do
    before { sign_in(ivan) }

    it "signs user out" do
      delete session_path
      get user_path(ivan)

      expect(response).to redirect_to(new_session_path)
    end
  end
end
