require "rails_helper"

RSpec.describe "Users", type: :request do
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

      expect(response).to have_http_status(:unprocessable_entity)
    end

    it "redirects authenticated user without creating new user" do
      sign_in(users(:one))

      expect do
        post sign_up_path, params: { user: valid_user_params }
      end.not_to change(User, :count)

      expect(response).to redirect_to(bank_accounts_path)
    end
  end

  describe "GET /users/:id" do
    it "redirects guest to sign in page" do
      get user_path(users(:one))

      expect(response).to redirect_to(new_session_path)
    end

    it "renders current user profile" do
      sign_in(users(:one))

      get user_path(users(:two))

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(users(:one).name)
      expect(response.body).not_to include(users(:two).name)
    end
  end

  describe "GET /users/:id/edit" do
    it "redirects guest to sign in page" do
      get edit_user_path(users(:one))

      expect(response).to redirect_to(new_session_path)
    end

    it "renders edit form for current user" do
      sign_in(users(:one))

      get edit_user_path(users(:two))

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(users(:one).email)
    end
  end

  describe "PATCH /users/:id" do
    it "updates current user and ignores id from params" do
      sign_in(users(:one))

      patch user_path(users(:two)), params: {
        user: {
          name: "Updated Ivan",
          address: "Updated Address",
          phone_number: users(:one).phone_number,
          email: users(:one).email
        }
      }

      expect(response).to redirect_to(user_path(users(:one)))
      expect(users(:one).reload.name).to eq("Updated Ivan")
      expect(users(:two).reload.name).to eq("Petr Petrov")
    end

    it "does not require password when password params are blank" do
      sign_in(users(:one))

      patch user_path(users(:one)), params: {
        user: valid_update_params.merge(password: "", password_confirmation: "")
      }

      expect(response).to redirect_to(user_path(users(:one)))
      expect(users(:one).reload.name).to eq("Ivan Without Password Change")
    end

    it "renders edit form with invalid params" do
      sign_in(users(:one))

      patch user_path(users(:one)), params: {
        user: valid_update_params.merge(email: "wrong-email")
      }

      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe "DELETE /users/:id" do
    it "deactivates current user and ignores id from params" do
      sign_in(users(:one))

      delete user_path(users(:two))

      expect(response).to redirect_to(root_path)
      expect(users(:one).reload.status).to eq("inactive")
      expect(users(:two).reload.status).to eq("active")
    end

    it "redirects guest to sign in page" do
      delete user_path(users(:one))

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
      address: users(:one).address,
      phone_number: users(:one).phone_number,
      email: users(:one).email
    }
  end
end
