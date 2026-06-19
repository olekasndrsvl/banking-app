require "rails_helper"

RSpec.describe "BankAccounts", type: :request do
  let(:ivan) { FactoryBot.create(:user, name: "Ivan Ivanov") }
  let(:petr) { FactoryBot.create(:user, name: "Petr Petrov") }
  let(:ivan_debit) do
    FactoryBot.create(:bank_account, user: ivan, account_type: "debit", balance: 1786)
  end
  let(:petr_debit) do
    FactoryBot.create(:bank_account, user: petr, account_type: "debit", balance: 4200)
  end

  describe "GET /bank_accounts" do
    it "redirects guest to sign in page" do
      get bank_accounts_path

      expect(response).to redirect_to(new_session_path)
    end

    context "when user is authenticated" do
      before { sign_in(ivan) }

      it "renders current user accounts" do
        ivan_debit
        petr_debit

        get bank_accounts_path

        expect(response).to have_http_status(:ok)
        expect(response.body).to include(ivan_debit.account_number)
        expect(response.body).not_to include(petr_debit.account_number)
      end

      it "paginates current user accounts" do
        old_account = FactoryBot.create(
          :bank_account,
          user: ivan,
          account_number: "PAGINATION_OLD",
          account_type: "debit",
          created_at: 10.years.ago
        )

        10.times do |index|
          FactoryBot.create(
            :bank_account,
            user: ivan,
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
  end

  describe "GET /bank_accounts/new" do
    it "redirects guest to sign in page" do
      get new_bank_account_path

      expect(response).to redirect_to(new_session_path)
    end

    context "when user is authenticated" do
      before { sign_in(ivan) }

      it "renders new account form" do
        get new_bank_account_path

        expect(response).to have_http_status(:ok)
      end
    end
  end

  describe "POST /bank_accounts" do
    before { sign_in(ivan) }

    it "creates bank account for current user" do
      expect do
        post bank_accounts_path, params: { bank_account: { account_type: "debit" } }
      end.to change(BankAccount, :count).by(1)

      account = BankAccount.order(:created_at).last

      expect(response).to redirect_to(bank_accounts_path)
      expect(account.user).to eq(ivan)
      expect(account.account_type).to eq("debit")
      expect(account.status).to eq("active")
    end

    it "ignores status param" do
      post bank_accounts_path, params: {
        bank_account: {
          account_type: "savings",
          status: "inactive"
        }
      }

      expect(BankAccount.order(:created_at).last.status).to eq("active")
    end

    it "does not create bank account with invalid account type" do
      expect do
        post bank_accounts_path, params: { bank_account: { account_type: "system" } }
      end.not_to change(BankAccount, :count)

      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  describe "GET /bank_accounts/:id" do
    before { sign_in(ivan) }

    it "renders current user account" do
      get bank_account_path(ivan_debit)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(ivan_debit.account_number)
    end

    it "does not allow access to another user's account" do
      get bank_account_path(petr_debit)

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "GET /bank_accounts/:id/edit" do
    before { sign_in(ivan) }

    it "renders edit form for current user account" do
      get edit_bank_account_path(ivan_debit)

      expect(response).to have_http_status(:ok)
    end

    it "does not allow editing another user's account" do
      get edit_bank_account_path(petr_debit)

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "PATCH /bank_accounts/:id" do
    before { sign_in(ivan) }

    it "deposits money to current user account" do
      account = ivan_debit

      expect do
        patch bank_account_path(account), params: { bank_account: { balance: 100 } }
      end.to change(Operation, :count).by(1)
                                      .and change { account.reload.balance }.by(100)

      expect(response).to redirect_to(bank_account_path(account))
    end

    it "renders edit form when deposit amount is invalid" do
      account = ivan_debit

      expect do
        patch bank_account_path(account), params: { bank_account: { balance: 0 } }
      end.not_to change(Operation, :count)

      expect(response).to have_http_status(:unprocessable_content)
    end

    it "does not allow depositing to another user's account" do
      patch bank_account_path(petr_debit), params: { bank_account: { balance: 100 } }

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "DELETE /bank_accounts/:id" do
    before { sign_in(ivan) }

    it "deactivates account with zero balance" do
      account = FactoryBot.create(:bank_account, user: ivan, account_type: "debit", balance: 0)

      delete bank_account_path(account)

      expect(response).to redirect_to(bank_accounts_path)
      expect(account.reload.status).to eq("inactive")
    end

    it "does not deactivate account with positive balance" do
      account = ivan_debit

      delete bank_account_path(account)

      expect(response).to redirect_to(bank_account_path(account))
      expect(account.reload.status).to eq("active")
    end

    it "does not allow deleting another user's account" do
      delete bank_account_path(petr_debit)

      expect(response).to have_http_status(:not_found)
      expect(petr_debit.reload.status).to eq("active")
    end
  end
end
