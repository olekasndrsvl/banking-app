require "rails_helper"

RSpec.describe "Bills", type: :request do
  describe "GET /bills" do
    it "redirects guest to sign in page" do
      get bills_path

      expect(response).to redirect_to(new_session_path)
    end

    it "renders bills for current user" do
      sign_in(users(:one))

      get bills_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(users(:two).email)
    end

    it "paginates issued and received bills independently" do
      sign_in(users(:one))
      old_issued_bill, newest_issued_bill = create_paginated_bills(
        issuer: users(:one),
        payer: users(:two),
        destination_account: bank_accounts(:ivan_debit),
        prefix: "Issued"
      )
      old_received_bill, newest_received_bill = create_paginated_bills(
        issuer: users(:two),
        payer: users(:one),
        destination_account: bank_accounts(:petr_debit),
        prefix: "Received"
      )

      get bills_path

      expect(response.body).to include(bill_title(newest_issued_bill))
      expect(response.body).to include(bill_title(newest_received_bill))
      expect(response.body).not_to include(bill_title(old_issued_bill))
      expect(response.body).not_to include(bill_title(old_received_bill))

      get bills_path, params: { issued_page: 2 }

      expect(response.body).to include(bill_title(old_issued_bill))
      expect(response.body).not_to include(bill_title(old_received_bill))

      get bills_path, params: { received_page: 2 }

      expect(response.body).to include(bill_title(old_received_bill))
    end
  end

  describe "GET /bills/new" do
    it "renders new bill form" do
      sign_in(users(:one))

      get new_bill_path

      expect(response).to have_http_status(:ok)
    end
  end

  describe "POST /bills" do
    it "creates bill from current user to payer account owner" do
      sign_in(users(:one))

      expect do
        post bills_path, params: { bill: valid_bill_params }
      end.to change(Bill, :count).by(1)

      bill = Bill.order(:created_at).last

      expect(response).to redirect_to(bill_path(bill))
      expect(bill.issuer).to eq(users(:one))
      expect(bill.payer).to eq(users(:two))
      expect(bill.destination_account).to eq(bank_accounts(:ivan_debit))
      expect(bill.status).to eq("issued")
    end

    it "ignores status param" do
      sign_in(users(:one))

      post bills_path, params: {
        bill: valid_bill_params.merge(status: "paid")
      }

      expect(Bill.order(:created_at).last.status).to eq("issued")
    end

    it "does not create bill with unknown payer account" do
      sign_in(users(:one))

      expect do
        post bills_path, params: {
          bill: valid_bill_params.merge(payer_account_number: "UNKNOWN")
        }
      end.not_to change(Bill, :count)

      expect(response).to have_http_status(:unprocessable_entity)
    end

    it "does not create bill for current user account" do
      sign_in(users(:one))

      expect do
        post bills_path, params: {
          bill: valid_bill_params.merge(payer_account_number: bank_accounts(:ivan_savings).account_number)
        }
      end.not_to change(Bill, :count)

      expect(response).to have_http_status(:unprocessable_entity)
    end

    it "does not create bill with another user's destination account" do
      sign_in(users(:one))

      expect do
        post bills_path, params: {
          bill: valid_bill_params.merge(destination_account_id: bank_accounts(:petr_debit).id)
        }
      end.not_to change(Bill, :count)

      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe "GET /bills/:id" do
    it "renders bill for issuer" do
      sign_in(users(:one))

      get bill_path(bills(:issued_bill))

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(bills(:issued_bill).description)
    end

    it "renders bill for payer" do
      sign_in(users(:two))

      get bill_path(bills(:issued_bill))

      expect(response).to have_http_status(:ok)
    end

    it "does not allow access to unrelated bill" do
      sign_in(users(:four))

      get bill_path(bills(:issued_bill))

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "GET /bills/:id/edit" do
    it "renders edit form for issued bill issuer" do
      sign_in(users(:one))

      get edit_bill_path(bills(:issued_bill))

      expect(response).to have_http_status(:ok)
    end

    it "does not allow payer to edit bill" do
      sign_in(users(:two))

      get edit_bill_path(bills(:issued_bill))

      expect(response).to have_http_status(:not_found)
    end

    it "redirects when bill is not editable" do
      sign_in(users(:two))

      get edit_bill_path(bills(:paid_bill))

      expect(response).to redirect_to(bill_path(bills(:paid_bill)))
    end
  end

  describe "PATCH /bills/:id" do
    it "updates issued bill by issuer" do
      sign_in(users(:one))
      bill = bills(:issued_bill)

      patch bill_path(bill), params: {
        bill: valid_bill_params.merge(amount: 333, description: "Updated bill")
      }

      expect(response).to redirect_to(bill_path(bill))
      expect(bill.reload.amount).to eq(333)
      expect(bill.description).to eq("Updated bill")
    end

    it "does not update bill with invalid payer account" do
      sign_in(users(:one))
      bill = bills(:issued_bill)

      patch bill_path(bill), params: {
        bill: valid_bill_params.merge(payer_account_number: "UNKNOWN", amount: 999)
      }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(bill.reload.amount).to eq(1250)
    end

    it "does not update paid bill" do
      sign_in(users(:two))
      bill = bills(:paid_bill)

      patch bill_path(bill), params: {
        bill: valid_bill_params.merge(amount: 999)
      }

      expect(response).to redirect_to(bill_path(bill))
      expect(bill.reload.amount).to eq(700)
    end
  end

  describe "DELETE /bills/:id" do
    it "revokes issued bill by issuer" do
      sign_in(users(:one))
      bill = bills(:issued_bill)

      delete bill_path(bill)

      expect(response).to redirect_to(bills_path)
      expect(bill.reload.status).to eq("revoked")
    end

    it "does not allow payer to revoke bill" do
      sign_in(users(:two))

      delete bill_path(bills(:issued_bill))

      expect(response).to have_http_status(:not_found)
      expect(bills(:issued_bill).reload.status).to eq("issued")
    end

    it "does not revoke paid bill" do
      sign_in(users(:two))
      bill = bills(:paid_bill)

      delete bill_path(bill)

      expect(response).to redirect_to(bill_path(bill))
      expect(bill.reload.status).to eq("paid")
    end
  end

  describe "GET /bills/:id/payment" do
    it "renders payment form for payer" do
      sign_in(users(:two))

      get payment_bill_path(bills(:issued_bill))

      expect(response).to have_http_status(:ok)
    end

    it "redirects issuer from payment form" do
      sign_in(users(:one))

      get payment_bill_path(bills(:issued_bill))

      expect(response).to redirect_to(bill_path(bills(:issued_bill)))
    end
  end

  describe "POST /bills/:id/pay" do
    it "pays bill from selected source account" do
      sign_in(users(:two))
      bill = bills(:issued_bill)
      source_account = bank_accounts(:petr_debit)

      expect(Operation).to receive(:bill_payment!)
                             .with(bill: bill, source_account: source_account)
                             .and_call_original

      post pay_bill_path(bill), params: { source_account_id: source_account.id }

      expect(response).to redirect_to(bill_path(bill))
      expect(bill.reload.status).to eq("paid")
      expect(bill.source_account_id).to eq(source_account.id)
      expect(bill.paid_at).to be_present
    end

    it "renders payment form when source account is missing" do
      sign_in(users(:two))

      expect(Operation).not_to receive(:bill_payment!)

      expect do
        post pay_bill_path(bills(:issued_bill)), params: { source_account_id: "" }
      end.not_to change(Operation, :count)

      expect(response).to have_http_status(:unprocessable_entity)
    end

    it "renders payment form when source account has insufficient funds" do
      sign_in(users(:two))
      bill = bills(:issued_bill)
      source_account = bank_accounts(:petr_debit)

      expect(Operation).to receive(:bill_payment!)
                             .with(bill: bill, source_account: source_account)
                             .and_raise(record_invalid_error(:amount, :insufficient_funds))

      post pay_bill_path(bill), params: { source_account_id: source_account.id }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(bill.reload.status).to eq("issued")
    end

    it "does not allow issuer to pay bill" do
      sign_in(users(:one))

      expect(Operation).not_to receive(:bill_payment!)

      expect do
        post pay_bill_path(bills(:issued_bill)), params: { source_account_id: bank_accounts(:ivan_debit).id }
      end.not_to change(Operation, :count)

      expect(response).to redirect_to(bill_path(bills(:issued_bill)))
    end
  end

  def valid_bill_params
    {
      payer_account_number: bank_accounts(:petr_debit).account_number,
      destination_account_id: bank_accounts(:ivan_debit).id,
      amount: 250,
      due_date: 3.days.from_now,
      description: "New bill"
    }
  end

  def create_paginated_bills(issuer:, payer:, destination_account:, prefix:)
    old_bill = Bill.create!(
      issuer: issuer,
      payer: payer,
      destination_account: destination_account,
      amount: 100,
      status: "issued",
      description: "#{prefix} old",
      due_date: 3.days.from_now,
      issued_at: 1.day.ago,
      created_at: 10.years.ago
    )

    newest_bill = bills_per_page.times.map do |index|
      Bill.create!(
        issuer: issuer,
        payer: payer,
        destination_account: destination_account,
        amount: 100 + index,
        status: "issued",
        description: "#{prefix} new #{index}",
        due_date: 3.days.from_now,
        issued_at: Time.zone.local(2030, 1, 1) + index.seconds,
        created_at: Time.zone.local(2030, 1, 1) + index.seconds
      )
    end.last

    [ old_bill, newest_bill ]
  end

  def bills_per_page
    Rails.configuration.x.pagination.bills_per_page
  end

  def bill_title(bill)
    I18n.t("bills.bill_card.bill_title", id: bill.id)
  end

  def record_invalid_error(attribute, error)
    operation = Operation.new
    operation.errors.add(attribute, error)
    ActiveRecord::RecordInvalid.new(operation)
  end
end
