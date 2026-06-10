# frozen_string_literal: true

class BillsController < ApplicationController
  before_action :set_bill, only: %i[show payment pay]
  before_action :set_editable_bill, only: %i[edit update destroy]

  def index
    @issued_bills = issued_bills_for(current_user, page: page_params[:issued_page])
    @received_bills = received_bills_for(current_user, page: page_params[:received_page])
  end

  def new
    @bill = current_user.issued_bills.new
    prepare_bill_form
  end

  def create
    @bill = current_user.issued_bills.new(status: "issued", issued_at: Time.current)

    if assign_bill_attributes && @bill.save
      broadcast_bills_update_for(@bill, @bill.issuer, @bill.payer)
      redirect_to @bill, notice: t("bills.create.success")
    else
      prepare_bill_form
      render :new, status: :unprocessable_entity
    end
  end

  def show
  end

  def edit
    prepare_bill_form
  end

  def update
    previous_issuer = @bill.issuer
    previous_payer = @bill.payer

    if assign_bill_attributes && @bill.save
      broadcast_bills_update_for(@bill, previous_issuer, previous_payer, @bill.issuer, @bill.payer)
      redirect_to @bill, notice: t("bills.update.success")
    else
      prepare_bill_form
      flash.now[:alert] = @bill.errors.full_messages.to_sentence
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    unless @bill.revocable_by?(current_user)
      return redirect_to bill_path(@bill), alert: t("bills.destroy.not_revocable")
    end

    @bill.update!(status: "revoked")
    broadcast_bills_update_for(@bill, @bill.issuer, @bill.payer)
    redirect_to bills_path, notice: t("bills.destroy.success")
  end

  def pay
    return redirect_to bill_path(@bill), alert: t("bills.payment.not_payable") unless @bill.payable_by?(current_user)

    source_account = current_user.bank_accounts.active.non_system.find(payment_params[:source_account_id])

    Operation.bill_payment!(bill: @bill, source_account: source_account)

    broadcast_bills_update_for(@bill, @bill.issuer, @bill.payer)
    redirect_to bill_path(@bill), notice: t("bills.pay.success")

  rescue ActiveRecord::RecordNotFound
    prepare_payment
    flash.now[:alert] = t("bills.payment.source_account_required")
    render :payment, status: :unprocessable_entity

  rescue ActiveRecord::RecordInvalid => e
    prepare_payment
    flash.now[:alert] = e.record.errors.full_messages.to_sentence
    render :payment, status: :unprocessable_entity
  end

  def payment
    return redirect_to bill_path(@bill), alert: t("bills.payment.not_payable") unless @bill.payable_by?(current_user)

    prepare_payment
  end

  private

  def broadcast_bills_update_for(bill, *users)
    users.compact.uniq(&:id).each do |user|
      broadcast_bills_index_update_for(user)
      broadcast_bill_show_update_for(bill, user)
    end
  end

  def broadcast_bill_show_update_for(bill, user)
    bill = Bill.includes(:issuer, :payer, :destination_account).find(bill.id)

    Turbo::StreamsChannel.broadcast_update_to(
      [ user, :bills ],
      target: ActionView::RecordIdentifier.dom_id(bill, :show),
      partial: "bills/show_content",
      locals: { bill: bill, viewer: user }
    )
  end

  def broadcast_bills_index_update_for(*users)
    users.compact.uniq(&:id).each do |user|
      Turbo::StreamsChannel.broadcast_update_to(
        [ user, :bills ],
        target: "issued_bills_list",
        partial: "bills/issued_bills",
        locals: { issued_bills: issued_bills_for(user), viewer: user }
      )

      Turbo::StreamsChannel.broadcast_update_to(
        [ user, :bills ],
        target: "received_bills_list",
        partial: "bills/received_bills",
        locals: { received_bills: received_bills_for(user), viewer: user }
      )
    end
  end

  def issued_bills_for(user, page: nil)
    user
      .issued_bills
      .includes(:payer)
      .order(created_at: :desc)
      .page(page)
      .per(bills_per_page)
  end

  def received_bills_for(user, page: nil)
    user
      .received_bills
      .includes(:issuer)
      .order(created_at: :desc)
      .page(page)
      .per(bills_per_page)
  end

  def set_bill
    @bill = Bill
              .includes(:issuer, :payer, :destination_account)
              .where("issuer_id = :user_id OR payer_id = :user_id", user_id: current_user.id)
              .find(bill_id_param)
  end

  def set_editable_bill
    @bill = current_user.issued_bills.includes(:payer, :destination_account).find(bill_id_param)
    return if @bill.editable_by?(current_user)

    redirect_to bill_path(@bill), alert: t("bills.edit.not_editable")
  end

  def prepare_payment
    @source_accounts = current_user.bank_accounts.active.non_system.order(created_at: :desc)
  end

  def prepare_bill_form
    @payer_account_number = @bill.payer&.bank_accounts&.active&.non_system&.first&.account_number
    @destination_accounts = current_user.bank_accounts.active.non_system.order(:account_number)
  end

  def assign_bill_attributes
    attrs = bill_params
    payer_account = find_payer_account(attrs[:payer_account_number])
    destination_account = find_destination_account(attrs[:destination_account_id])

    @bill.assign_attributes(attrs.except(:payer_account_number, :destination_account_id))
    @bill.payer = payer_account&.user
    @bill.destination_account = destination_account

    @bill.errors.add(:base, t("bills.form.payer_account_not_found")) if payer_account.nil?
    @bill.errors.add(:base, t("bills.form.destination_account_not_found")) if destination_account.nil?
    @bill.errors.add(:base, t("bills.form.same_user")) if payer_account&.user_id == current_user.id

    payer_account.present? && destination_account.present? && payer_account.user_id != current_user.id
  end

  def find_payer_account(account_number)
    BankAccount
      .active
      .non_system
      .joins(:user)
      .merge(User.active)
      .find_by(account_number: account_number)
  end

  def find_destination_account(account_id)
    current_user.bank_accounts.active.non_system.find_by(id: account_id)
  end

  def payment_params
    params.permit(:source_account_id)
  end

  def page_params
    params.permit(:issued_page, :received_page)
  end

  def bills_per_page
    Rails.configuration.x.pagination.bills_per_page
  end

  def bill_id_param
    params.require(:id)
  end

  def bill_params
    params.require(:bill).permit(:payer_account_number,
                                 :destination_account_id,
                                 :amount,
                                 :due_date, :description)
  end
end
