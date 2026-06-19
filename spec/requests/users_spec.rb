require "rails_helper"

RSpec.describe "Users", type: :request do
  let(:ivan) do
    FactoryBot.create(
      :user,
      name: "Ivan Ivanov",
      address: "Moscow",
      email: "ivan@example.com",
      phone_number: "79000000001"
    )
  end
  let(:petr) do
    FactoryBot.create(
      :user,
      name: "Petr Petrov",
      address: "Saint Petersburg",
      email: "petr@example.com",
      phone_number: "79000000002"
    )
  end

  describe "GET /sign_up" do
    it "renders registration form" do
      get sign_up_path

      expect(response).to have_http_status(:ok)
    end
  end

  describe "POST /sign_up" do
    it "creates user and redirects to bank accounts path" do
      expect do
        post sign_up_path, params: { user: valid_user_params }
      end.to change(User, :count).by(1)

      expect(response).to redirect_to(bank_accounts_path)
    end

    it "does not create user with invalid params" do
      expect do
        post sign_up_path, params: { user: valid_user_params.merge(email: "wrong-email") }
      end.not_to change(User, :count)

      expect(response).to have_http_status(:unprocessable_content)
    end

    context "when user is authenticated" do
      before { sign_in(ivan) }

      it "redirects without creating new user" do
        expect do
          post sign_up_path, params: { user: valid_user_params }
        end.not_to change(User, :count)

        expect(response).to redirect_to(bank_accounts_path)
      end
    end
  end

  describe "GET /users/:id" do
    it "redirects guest to sign in page" do
      get user_path(ivan)

      expect(response).to redirect_to(new_session_path)
    end

    context "when user is authenticated" do
      before { sign_in(ivan) }

      it "renders current user profile" do
        get user_path(petr)

        expect(response).to have_http_status(:ok)
        expect(response.body).to include(ivan.name)
        expect(response.body).not_to include(petr.name)
      end
    end
  end

  describe "GET /users/:id/edit" do
    it "redirects guest to sign in page" do
      get edit_user_path(ivan)

      expect(response).to redirect_to(new_session_path)
    end

    context "when user is authenticated" do
      before { sign_in(ivan) }

      it "renders edit form for current user" do
        get edit_user_path(petr)

        expect(response).to have_http_status(:ok)
        expect(response.body).to include(ivan.email)
      end
    end
  end

  describe "PATCH /users/:id" do
    before { sign_in(ivan) }

    it "updates current user and ignores id from params" do
      patch user_path(petr), params: {
        user: {
          name: "Updated Ivan",
          address: "Updated Address",
          phone_number: ivan.phone_number,
          email: ivan.email
        }
      }

      expect(response).to redirect_to(user_path(ivan))
      expect(ivan.reload.name).to eq("Updated Ivan")
      expect(petr.reload.name).to eq("Petr Petrov")
    end

    it "does not require password when password params are blank" do
      patch user_path(ivan), params: {
        user: valid_update_params.merge(password: "", password_confirmation: "")
      }

      expect(response).to redirect_to(user_path(ivan))
      expect(ivan.reload.name).to eq("Ivan Without Password Change")
    end

    it "renders edit form with invalid params" do
      patch user_path(ivan), params: {
        user: valid_update_params.merge(email: "wrong-email")
      }

      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  describe "DELETE /users/:id" do
    context "when user is authenticated" do
      before { sign_in(ivan) }

      it "deactivates current user and ignores id from params" do
        delete user_path(petr)

        expect(response).to redirect_to(root_path)
        expect(ivan.reload.status).to eq("inactive")
        expect(petr.reload.status).to eq("active")
      end
    end

    it "redirects guest to sign in page" do
      delete user_path(ivan)

      expect(response).to redirect_to(new_session_path)
    end
  end

  def valid_user_params
    {
      name: "New User",
      address: "Moscow",
      phone_number: "79000000100",
      email: "new.user@example.com",
      password: "password",
      password_confirmation: "password"
    }
  end

  def valid_update_params
    {
      name: "Ivan Without Password Change",
      address: ivan.address,
      phone_number: ivan.phone_number,
      email: ivan.email
    }
  end
end
