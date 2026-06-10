# frozen_string_literal: true

class BankAccountsController < ApplicationController
  before_action :set_bank_account, only: %i[show edit update destroy]

  def index
    @bank_accounts = current_user
                       .bank_accounts
                       .order(created_at: :desc)
                       .page(page_params[:page])
                       .per(bank_accounts_per_page)
  end

  def new
    @bank_account = current_user.bank_accounts.new
  end

  def show
    @operations = Operation
                    .where(source_account: @bank_account)
                    .or(Operation.where(destination_account: @bank_account))
                    .includes(:source_account, :destination_account)
                    .order(performed_at: :desc, created_at: :desc).limit(5)
  end

  def edit
  end

  def update
    Operation.deposit!(
      destination_account: @bank_account,
      amount: bank_account_params_for_update[:balance],
      description: t("bank_accounts.update.deposit_description")
    )

    redirect_to bank_account_path(@bank_account),
                notice: t("bank_accounts.update.account_update_success")
  rescue ActiveRecord::RecordInvalid => e
    @bank_account.errors.merge!(e.record.errors)
    flash.now[:alert] = e.record.errors.full_messages.to_sentence
    render :edit, status: :unprocessable_entity
  end

  def create
    @bank_account = current_user.bank_accounts.new(bank_account_params)
    if @bank_account.save
      BankAccounts::Broadcaster.broadcast_index_update_for(current_user)
      redirect_to bank_accounts_path, notice: t("bank_accounts.create.account_create_success")
    else
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    if @bank_account.balance.zero?
      @bank_account.update(status: "inactive")
      BankAccounts::Broadcaster.broadcast_index_update_for(current_user)
      redirect_to bank_accounts_path, notice: t("bank_accounts.destroy.success")
    else
      redirect_to bank_account_path(@bank_account),
                  alert: t("bank_accounts.destroy.balance_must_be_zero")
    end
  end

  private

  def bank_account_params
    params.require(:bank_account).permit(:account_type)
  end

  def bank_account_params_for_update
    params.require(:bank_account).permit(:balance)
  end

  def set_bank_account
    @bank_account = current_user.bank_accounts.find(params[:id])
  end

  def page_params
    params.permit(:page)
  end

  def bank_accounts_per_page
    Rails.configuration.x.pagination.bank_accounts_per_page
  end
end
