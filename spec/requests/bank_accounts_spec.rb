require "rails_helper"

RSpec.describe "BankAccounts", type: :request do
  describe "GET /bank_accounts" do
    it "redirects guest to sign in page" do
      get bank_accounts_path

      expect(response).to redirect_to(new_session_path)
    end

    it "renders current user accounts" do
      sign_in(users(:one))

      get bank_accounts_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(bank_accounts(:ivan_debit).account_number)
      expect(response.body).not_to include(bank_accounts(:petr_debit).account_number)
    end

    it "paginates current user accounts" do
      sign_in(users(:one))
      old_account = users(:one).bank_accounts.create!(
        account_number: "PAGINATION_OLD",
        account_type: "debit",
        created_at: 10.years.ago
      )

      10.times do |index|
        users(:one).bank_accounts.create!(
          account_number: "PAGINATION_NEW_#{index}",
          account_type: "debit",
          created_at: Time.zone.local(2030, 1, 1) + index.seconds
        )
      end

      get bank_accounts_path

      expect(response.body).to include("PAGINATION_NEW_9")
      expect(response.body).not_to include(old_account.account_number)

      get bank_accounts_path, params: { page: 2 }

      expect(response.body).to include(old_account.account_number)
    end
  end

  describe "GET /bank_accounts/new" do
    it "redirects guest to sign in page" do
      get new_bank_account_path

      expect(response).to redirect_to(new_session_path)
    end

    it "renders new account form" do
      sign_in(users(:one))

      get new_bank_account_path

      expect(response).to have_http_status(:ok)
    end
  end

  describe "POST /bank_accounts" do
    it "creates bank account for current user" do
      sign_in(users(:one))

      expect do
        post bank_accounts_path, params: { bank_account: { account_type: "debit" } }
      end.to change(BankAccount, :count).by(1)

      account = BankAccount.order(:created_at).last

      expect(response).to redirect_to(bank_accounts_path)
      expect(account.user).to eq(users(:one))
      expect(account.account_type).to eq("debit")
      expect(account.status).to eq("active")
    end

    it "ignores status param" do
      sign_in(users(:one))

      post bank_accounts_path, params: {
        bank_account: {
          account_type: "savings",
          status: "inactive"
        }
      }

      expect(BankAccount.order(:created_at).last.status).to eq("active")
    end

    it "does not create bank account with invalid account type" do
      sign_in(users(:one))

      expect do
        post bank_accounts_path, params: { bank_account: { account_type: "system" } }
      end.not_to change(BankAccount, :count)

      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe "GET /bank_accounts/:id" do
    it "renders current user account" do
      sign_in(users(:one))

      get bank_account_path(bank_accounts(:ivan_debit))

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(bank_accounts(:ivan_debit).account_number)
    end

    it "does not allow access to another user's account" do
      sign_in(users(:one))

      get bank_account_path(bank_accounts(:petr_debit))

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "GET /bank_accounts/:id/edit" do
    it "renders edit form for current user account" do
      sign_in(users(:one))

      get edit_bank_account_path(bank_accounts(:ivan_debit))

      expect(response).to have_http_status(:ok)
    end

    it "does not allow editing another user's account" do
      sign_in(users(:one))

      get edit_bank_account_path(bank_accounts(:petr_debit))

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "PATCH /bank_accounts/:id" do
    it "deposits money to current user account" do
      sign_in(users(:one))
      account = bank_accounts(:ivan_debit)

      expect do
        patch bank_account_path(account), params: { bank_account: { balance: 100 } }
      end.to change(Operation, :count).by(1)
                                      .and change { account.reload.balance }.by(100)

      expect(response).to redirect_to(bank_account_path(account))
    end

    it "renders edit form when deposit amount is invalid" do
      sign_in(users(:one))
      account = bank_accounts(:ivan_debit)

      expect do
        patch bank_account_path(account), params: { bank_account: { balance: 0 } }
      end.not_to change(Operation, :count)

      expect(response).to have_http_status(:unprocessable_entity)
    end

    it "does not allow depositing to another user's account" do
      sign_in(users(:one))

      patch bank_account_path(bank_accounts(:petr_debit)), params: { bank_account: { balance: 100 } }

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "DELETE /bank_accounts/:id" do
    it "deactivates account with zero balance" do
      sign_in(users(:one))
      account = users(:one).bank_accounts.create!(account_type: "debit")

      delete bank_account_path(account)

      expect(response).to redirect_to(bank_accounts_path)
      expect(account.reload.status).to eq("inactive")
    end

    it "does not deactivate account with positive balance" do
      sign_in(users(:one))
      account = bank_accounts(:ivan_debit)

      delete bank_account_path(account)

      expect(response).to redirect_to(bank_account_path(account))
      expect(account.reload.status).to eq("active")
    end

    it "does not allow deleting another user's account" do
      sign_in(users(:one))

      delete bank_account_path(bank_accounts(:petr_debit))

      expect(response).to have_http_status(:not_found)
      expect(bank_accounts(:petr_debit).reload.status).to eq("active")
    end
  end
end
