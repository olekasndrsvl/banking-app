require "rails_helper"

RSpec.describe "Bills", type: :request do
  let(:ivan) do
    FactoryBot.create(:user, name: "Ivan Ivanov", email: "ivan@example.com", phone_number: "79000000001")
  end
  let(:petr) do
    FactoryBot.create(:user, name: "Petr Petrov", email: "petr@example.com", phone_number: "79000000002")
  end
  let(:unrelated_user) { FactoryBot.create(:user, name: "Unrelated User") }
  let(:ivan_debit) do
    FactoryBot.create(:bank_account, user: ivan, account_type: "debit", balance: 1786)
  end
  let(:ivan_savings) do
    FactoryBot.create(:bank_account, user: ivan, account_type: "savings", balance: 3287)
  end
  let(:petr_debit) do
    FactoryBot.create(:bank_account, user: petr, account_type: "debit", balance: 4200)
  end
  let(:issued_bill) do
    FactoryBot.create(
      :bill,
      issuer: ivan,
      payer: petr,
      destination_account: ivan_debit,
      amount: 1250,
      description: "Payment for services"
    )
  end
  let(:paid_bill) do
    FactoryBot.create(
      :bill,
      issuer: petr,
      payer: ivan,
      destination_account: petr_debit,
      source_account_id: ivan_savings.id,
      amount: 700,
      status: "paid",
      paid_at: Time.current
    )
  end

  describe "GET /bills" do
    it "redirects guest to sign in page" do
      get bills_path

      expect(response).to redirect_to(new_session_path)
    end

    context "when user is authenticated" do
      before { sign_in(ivan) }

      context "with an issued bill" do
        before { issued_bill }

        it "renders bills for current user" do
          get bills_path

          expect(response).to have_http_status(:ok)
          expect(response.body).to include(issued_bill.payer.email)
        end
      end

      it "paginates issued and received bills independently" do
        old_issued_bill, newest_issued_bill = create_paginated_bills(
          issuer: ivan,
          payer: petr,
          destination_account: ivan_debit,
          prefix: "Issued"
        )
        old_received_bill, newest_received_bill = create_paginated_bills(
          issuer: petr,
          payer: ivan,
          destination_account: petr_debit,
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
  end

  describe "GET /bills/new" do
    before { sign_in(ivan) }

    it "renders new bill form" do
      get new_bill_path

      expect(response).to have_http_status(:ok)
    end
  end

  describe "POST /bills" do
    before { sign_in(ivan) }

    it "creates bill from current user to payer account owner" do
      expect do
        post bills_path, params: { bill: valid_bill_params }
      end.to change(Bill, :count).by(1)

      bill = Bill.order(:created_at).last

      expect(response).to redirect_to(bill_path(bill))
      expect(bill.issuer).to eq(ivan)
      expect(bill.payer).to eq(petr)
      expect(bill.destination_account).to eq(ivan_debit)
      expect(bill.status).to eq("issued")
    end

    it "ignores status param" do
      post bills_path, params: {
        bill: valid_bill_params.merge(status: "paid")
      }

      expect(Bill.order(:created_at).last.status).to eq("issued")
    end

    it "does not create bill with unknown payer account" do
      expect do
        post bills_path, params: {
          bill: valid_bill_params.merge(payer_account_number: "UNKNOWN")
        }
      end.not_to change(Bill, :count)

      expect(response).to have_http_status(:unprocessable_content)
    end

    it "does not create bill for current user account" do
      expect do
        post bills_path, params: {
          bill: valid_bill_params.merge(payer_account_number: ivan_savings.account_number)
        }
      end.not_to change(Bill, :count)

      expect(response).to have_http_status(:unprocessable_content)
    end

    it "does not create bill with another user's destination account" do
      expect do
        post bills_path, params: {
          bill: valid_bill_params.merge(destination_account_id: petr_debit.id)
        }
      end.not_to change(Bill, :count)

      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  describe "GET /bills/:id" do
    context "when current user is the issuer" do
      before { sign_in(ivan) }

      it "renders bill" do
        get bill_path(issued_bill)

        expect(response).to have_http_status(:ok)
        expect(response.body).to include(issued_bill.description)
      end
    end

    context "when current user is the payer" do
      before { sign_in(petr) }

      it "renders bill" do
        get bill_path(issued_bill)

        expect(response).to have_http_status(:ok)
      end
    end

    context "when current user is unrelated to the bill" do
      before { sign_in(unrelated_user) }

      it "does not allow access" do
        get bill_path(issued_bill)

        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe "GET /bills/:id/edit" do
    context "when current user is the issuer of an issued bill" do
      before { sign_in(ivan) }

      it "renders edit form" do
        get edit_bill_path(issued_bill)

        expect(response).to have_http_status(:ok)
      end
    end

    context "when current user is the payer" do
      before { sign_in(petr) }

      it "does not allow editing" do
        get edit_bill_path(issued_bill)

        expect(response).to have_http_status(:not_found)
      end
    end

    context "when bill is not editable" do
      before { sign_in(petr) }

      it "redirects to bill" do
        get edit_bill_path(paid_bill)

        expect(response).to redirect_to(bill_path(paid_bill))
      end
    end
  end

  describe "PATCH /bills/:id" do
    context "when current user is the issuer" do
      before { sign_in(ivan) }

      it "updates issued bill" do
        patch bill_path(issued_bill), params: {
          bill: valid_bill_params.merge(amount: 333, description: "Updated bill")
        }

        expect(response).to redirect_to(bill_path(issued_bill))
        expect(issued_bill.reload.amount).to eq(333)
        expect(issued_bill.description).to eq("Updated bill")
      end

      it "does not update bill with invalid payer account" do
        patch bill_path(issued_bill), params: {
          bill: valid_bill_params.merge(payer_account_number: "UNKNOWN", amount: 999)
        }

        expect(response).to have_http_status(:unprocessable_content)
        expect(issued_bill.reload.amount).to eq(1250)
      end
    end

    context "when bill is already paid" do
      before { sign_in(petr) }

      it "does not update bill" do
        patch bill_path(paid_bill), params: {
          bill: valid_bill_params.merge(amount: 999)
        }

        expect(response).to redirect_to(bill_path(paid_bill))
        expect(paid_bill.reload.amount).to eq(700)
      end
    end
  end

  describe "DELETE /bills/:id" do
    context "when current user is the issuer" do
      before { sign_in(ivan) }

      it "revokes issued bill" do
        delete bill_path(issued_bill)

        expect(response).to redirect_to(bills_path)
        expect(issued_bill.reload.status).to eq("revoked")
      end
    end

    context "when current user is the payer" do
      before { sign_in(petr) }

      it "does not allow revoking issued bill" do
        delete bill_path(issued_bill)

        expect(response).to have_http_status(:not_found)
        expect(issued_bill.reload.status).to eq("issued")
      end

      it "does not revoke paid bill" do
        delete bill_path(paid_bill)

        expect(response).to redirect_to(bill_path(paid_bill))
        expect(paid_bill.reload.status).to eq("paid")
      end
    end
  end

  describe "GET /bills/:id/payment" do
    context "when current user is the payer" do
      before { sign_in(petr) }

      it "renders payment form" do
        get payment_bill_path(issued_bill)

        expect(response).to have_http_status(:ok)
      end
    end

    context "when current user is the issuer" do
      before { sign_in(ivan) }

      it "redirects from payment form" do
        get payment_bill_path(issued_bill)

        expect(response).to redirect_to(bill_path(issued_bill))
      end
    end
  end

  describe "POST /bills/:id/pay" do
    context "when current user is the payer" do
      before { sign_in(petr) }

      it "pays bill from selected source account" do
        expect(Operation).to receive(:bill_payment!)
                               .with(bill: issued_bill, source_account: petr_debit)
                               .and_call_original

        post pay_bill_path(issued_bill), params: { source_account_id: petr_debit.id }

        expect(response).to redirect_to(bill_path(issued_bill))
        expect(issued_bill.reload.status).to eq("paid")
        expect(issued_bill.source_account_id).to eq(petr_debit.id)
        expect(issued_bill.paid_at).to be_present
      end

      it "renders payment form when source account is missing" do
        expect(Operation).not_to receive(:bill_payment!)

        expect do
          post pay_bill_path(issued_bill), params: { source_account_id: "" }
        end.not_to change(Operation, :count)

        expect(response).to have_http_status(:unprocessable_content)
      end

      it "renders payment form when source account has insufficient funds" do
        expect(Operation).to receive(:bill_payment!)
                               .with(bill: issued_bill, source_account: petr_debit)
                               .and_raise(record_invalid_error(:amount, :insufficient_funds))

        post pay_bill_path(issued_bill), params: { source_account_id: petr_debit.id }

        expect(response).to have_http_status(:unprocessable_content)
        expect(issued_bill.reload.status).to eq("issued")
      end
    end

    context "when current user is the issuer" do
      before { sign_in(ivan) }

      it "does not allow paying bill" do
        expect(Operation).not_to receive(:bill_payment!)

        expect do
          post pay_bill_path(issued_bill), params: { source_account_id: ivan_debit.id }
        end.not_to change(Operation, :count)

        expect(response).to redirect_to(bill_path(issued_bill))
      end
    end
  end

  def valid_bill_params
    {
      payer_account_number: petr_debit.account_number,
      destination_account_id: ivan_debit.id,
      amount: 250,
      due_date: 3.days.from_now,
      description: "New bill"
    }
  end

  def create_paginated_bills(issuer:, payer:, destination_account:, prefix:)
    old_bill = FactoryBot.create(
      :bill,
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
      FactoryBot.create(
        :bill,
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
    Bill.default_per_page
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
