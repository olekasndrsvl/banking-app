require "rails_helper"

RSpec.describe "Operations", type: :request do
  describe "GET /bank_accounts/:bank_account_id/operations" do
    it "redirects guest to sign in page" do
      get bank_account_operations_path(bank_accounts(:ivan_debit))

      expect(response).to redirect_to(new_session_path)
    end

    it "renders operations for current user bank account" do
      sign_in(users(:one))

      get bank_account_operations_path(bank_accounts(:ivan_debit))

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(operations(:transfer_to_petr).description)
      expect(response.body).not_to include(operations(:withdrawal_from_petr).description)
    end

    it "filters operations by type" do
      sign_in(users(:one))

      get bank_account_operations_path(bank_accounts(:ivan_debit)), params: { operation_type: "deposit" }

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(operations(:deposit_to_ivan).description)
      expect(response.body).not_to include(operations(:transfer_to_petr).description)
    end

    it "filters operations by amount" do
      sign_in(users(:one))

      get bank_account_operations_path(bank_accounts(:ivan_debit)), params: { min_amount: 900 }

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(operations(:deposit_to_ivan).description)
      expect(response.body).not_to include(operations(:transfer_to_petr).description)
    end

    it "does not allow access to another user's bank account" do
      sign_in(users(:one))

      get bank_account_operations_path(bank_accounts(:petr_debit))

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "GET /bank_accounts/:bank_account_id/operations/new" do
    it "renders new operation form" do
      sign_in(users(:one))

      get new_bank_account_operation_path(bank_accounts(:ivan_debit))

      expect(response).to have_http_status(:ok)
    end

    it "does not allow creating operation from another user's account" do
      sign_in(users(:one))

      get new_bank_account_operation_path(bank_accounts(:petr_debit))

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "POST /bank_accounts/:bank_account_id/operations" do
    it "creates transfer to current user's account" do
      sign_in(users(:one))
      source_account = bank_accounts(:ivan_debit)
      destination_account = bank_accounts(:ivan_savings)

      expect(Operation).to receive(:transfer!)
                             .with(
                               source_account: source_account,
                               destination_account: destination_account,
                               amount: "100",
                               description: "Test request transfer"
                             )

      post bank_account_operations_path(source_account), params: {
        operation: transfer_params(
          recipient_type: "self",
          destination_account_id: destination_account.id
        )
      }

      expect(response).to redirect_to(bank_account_path(source_account))
    end

    it "creates transfer to other user by account number" do
      sign_in(users(:one))
      source_account = bank_accounts(:ivan_debit)
      destination_account = bank_accounts(:petr_debit)

      expect(Operation).to receive(:transfer!)
                             .with(
                               source_account: source_account,
                               destination_account: destination_account,
                               amount: "100",
                               description: "Test request transfer"
                             )

      post bank_account_operations_path(source_account), params: {
        operation: transfer_params(
          recipient_type: "other",
          target_account_number: destination_account.account_number
        )
      }

      expect(response).to redirect_to(bank_account_path(source_account))
    end

    it "creates transfer to other user by phone number" do
      sign_in(users(:one))
      source_account = bank_accounts(:ivan_debit)
      destination_account = bank_accounts(:petr_debit)

      expect(Operation).to receive(:transfer!)
                             .with(
                               source_account: source_account,
                               destination_account: destination_account,
                               amount: "100",
                               description: "Test request transfer"
                             )

      post bank_account_operations_path(source_account), params: {
        operation: transfer_params(
          recipient_type: "other",
          target_phone_number: "+7 (900) 000-00-02"
        )
      }

      expect(response).to redirect_to(bank_account_path(source_account))
    end

    it "creates withdrawal" do
      sign_in(users(:one))
      source_account = bank_accounts(:ivan_debit)

      expect(Operation).to receive(:withdraw!)
                             .with(
                               source_account: source_account,
                               amount: "100",
                               description: "Cash withdrawal"
                             )

      post bank_account_operations_path(source_account), params: {
        operation: {
          operation_type: "withdrawal",
          amount: 100,
          description: "Cash withdrawal"
        }
      }

      expect(response).to redirect_to(bank_account_path(source_account))
    end

    it "renders form with invalid operation type" do
      sign_in(users(:one))

      expect(Operation).not_to receive(:transfer!)
      expect(Operation).not_to receive(:withdraw!)

      expect do
        post bank_account_operations_path(bank_accounts(:ivan_debit)), params: {
          operation: {
            operation_type: "deposit",
            amount: 100,
            description: "Invalid operation"
          }
        }
      end.not_to change(Operation, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(flash[:alert]).to eq(I18n.t("operations.create.invalid_operation_type"))
    end

    it "renders form when destination account is not found" do
      sign_in(users(:one))

      expect(Operation).not_to receive(:transfer!)

      expect do
        post bank_account_operations_path(bank_accounts(:ivan_debit)), params: {
          operation: transfer_params(recipient_type: "other", target_account_number: "UNKNOWN")
        }
      end.not_to change(Operation, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(flash[:alert]).to eq(I18n.t("operations.create.destination_not_found"))
    end

    it "renders form when destination account is the same as source account" do
      sign_in(users(:one))
      account = bank_accounts(:ivan_debit)

      expect(Operation).not_to receive(:transfer!)

      expect do
        post bank_account_operations_path(account), params: {
          operation: transfer_params(
            recipient_type: "other",
            target_account_number: account.account_number
          )
        }
      end.not_to change(Operation, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(flash[:alert]).to eq(I18n.t("operations.create.same_account"))
    end

    it "renders form when source account has insufficient funds" do
      sign_in(users(:one))
      source_account = bank_accounts(:ivan_debit)
      destination_account = bank_accounts(:ivan_savings)

      expect(Operation).to receive(:transfer!)
                             .with(
                               source_account: source_account,
                               destination_account: destination_account,
                               amount: source_account.balance.to_i.next.to_s,
                               description: "Test request transfer"
                             )
                             .and_raise(record_invalid_error(:amount, :insufficient_funds))

      post bank_account_operations_path(source_account), params: {
        operation: transfer_params(
          amount: source_account.balance.to_i.next,
          recipient_type: "self",
          destination_account_id: destination_account.id
        )
      }

      expect(response).to have_http_status(:unprocessable_entity)
    end

    it "does not allow creating operation from another user's account" do
      sign_in(users(:one))

      post bank_account_operations_path(bank_accounts(:petr_debit)), params: {
        operation: {
          operation_type: "withdrawal",
          amount: 100,
          description: "Wrong user withdrawal"
        }
      }

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "GET /operations/:id" do
    it "renders operation for related user" do
      sign_in(users(:one))

      get operation_path(operations(:transfer_to_petr), bank_account_id: bank_accounts(:ivan_debit).id)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(operations(:transfer_to_petr).description)
    end

    it "uses user related account when bank account param is missing" do
      sign_in(users(:one))

      get operation_path(operations(:transfer_to_petr))

      expect(response).to have_http_status(:ok)
    end

    it "does not allow access to unrelated operation" do
      sign_in(users(:four))

      get operation_path(operations(:transfer_to_petr))

      expect(response).to have_http_status(:not_found)
    end
  end

  def transfer_params(amount: 100, recipient_type:, destination_account_id: nil, target_account_number: nil,
                      target_phone_number: nil)
    {
      operation_type: "transfer",
      amount: amount,
      description: "Test request transfer",
      recipient_type: recipient_type,
      destination_account_id: destination_account_id,
      target_account_number: target_account_number,
      target_phone_number: target_phone_number
    }
  end

  def record_invalid_error(attribute, error)
    operation = Operation.new
    operation.errors.add(attribute, error)
    ActiveRecord::RecordInvalid.new(operation)
  end
end
