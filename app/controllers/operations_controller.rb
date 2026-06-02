# frozen_string_literal: true

class OperationsController < ApplicationController
  before_action :authenticate_user
  before_action :set_bank_account, only: %i[index new create]
  before_action :set_operation, only: :show

  def index
    @operation_filters = operation_filter_params
    @operations = filter_operations(bank_account_operations)
                    .includes(:source_account, :destination_account, :bill)
    @operations = sort_operations(@operations)
                    .page(page_params[:page])
                    .per(5)
  end

  def new
    @operation = @bank_account.outgoing_operations.new
    @user_accounts = current_user.bank_accounts.where.not(id: @bank_account.id)
  end

  def create
    case operation_params[:operation_type]
    when "transfer"
      create_transfer
    when "withdrawal"
      create_withdrawal
    else
      render_new_with_error(t("operations.create.invalid_operation_type"))
    end
  rescue ActiveRecord::RecordInvalid => e
    @operation = e.record
    @user_accounts = current_user.bank_accounts.where.not(id: @bank_account.id)
    flash.now[:alert] = e.record.errors.full_messages.to_sentence
    render :new, status: :unprocessable_entity
  end

  def show
    selected_account = current_user.bank_accounts.find_by(id: params[:bank_account_id])
    operation_account_ids = [ @operation.source_account_id, @operation.destination_account_id ]

    @bank_account = selected_account if operation_account_ids.include?(selected_account&.id)
    @bank_account ||= user_related_account(@operation)
  end

  private

  def set_bank_account
    @bank_account = current_user.bank_accounts.find(params[:bank_account_id])
  end

  def set_operation
    @operation = current_user_operations
                   .includes(:source_account, :destination_account, :bill)
                   .find(params.require(:id))
  end

  def current_user_operations
    account_ids = current_user.bank_accounts.select(:id)

    Operation
      .where(source_account_id: account_ids)
      .or(Operation.where(destination_account_id: account_ids))
  end

  def bank_account_operations
    Operation
      .where(source_account: @bank_account)
      .or(Operation.where(destination_account: @bank_account))
  end

  def operation_filter_params
    params.permit(:operation_type, :min_amount, :max_amount, :date_from, :date_to, :sort)
  end

  def filter_operations(operations)
    operations = filter_by_operation_type(operations)
    operations = filter_by_amount(operations)
    filter_by_date(operations)
  end

  def filter_by_operation_type(operations)
    return operations unless Operation::TYPES.include?(operation_filter_params[:operation_type])

    operations.where(operation_type: operation_filter_params[:operation_type])
  end

  def filter_by_amount(operations)
    min_amount = decimal_param(operation_filter_params[:min_amount])
    max_amount = decimal_param(operation_filter_params[:max_amount])

    operations = operations.where("amount >= ?", min_amount) if min_amount.present?
    operations = operations.where("amount <= ?", max_amount) if max_amount.present?
    operations
  end

  def filter_by_date(operations)
    date_from = date_param(operation_filter_params[:date_from])
    date_to = date_param(operation_filter_params[:date_to])

    operations = operations.where(performed_at: date_from.beginning_of_day..) if date_from.present?
    operations = operations.where(performed_at: ..date_to.end_of_day) if date_to.present?
    operations
  end

  def sort_operations(operations)
    case operation_filter_params[:sort]
    when "date_asc"
      operations.order(performed_at: :asc, created_at: :asc)
    when "amount_desc"
      operations.order(amount: :desc, performed_at: :desc)
    when "amount_asc"
      operations.order(amount: :asc, performed_at: :desc)
    else
      operations.order(performed_at: :desc, created_at: :desc)
    end
  end

  def decimal_param(value)
    return if value.blank?

    BigDecimal(value.to_s)
  rescue ArgumentError
    nil
  end

  def date_param(value)
    return if value.blank?

    Date.iso8601(value)
  rescue ArgumentError
    nil
  end

  def user_related_account(operation)
    return operation.source_account if operation.source_account.user_id == current_user.id
    return operation.destination_account if operation.destination_account.user_id == current_user.id

    operation.source_account
  end

  def operation_params
    params.require(:operation).permit(
      :operation_type,
      :amount,
      :destination_account_id,
      :description
    )
  end

  def recipient_params
    params.require(:operation).permit(
      :recipient_type,
      :target_account_number,
      :target_phone_number
    ).tap do |permitted|
      permitted[:target_phone_number] = PhoneNormalizer.normalize(permitted[:target_phone_number])
    end
  end

  def page_params
    params.permit(:page)
  end

  def find_destination_account
    permitted = recipient_params
    case permitted[:recipient_type]
    when "self"
      current_user.bank_accounts.active.find_by(id: operation_params[:destination_account_id])
    when "other"
      find_other_destination_account(permitted)
    end
  end

  def find_other_destination_account(permitted)
    if permitted[:target_account_number].present?
      BankAccount
        .active
        .non_system
        .joins(:user)
        .merge(User.active)
        .find_by(account_number: permitted[:target_account_number])
    elsif permitted[:target_phone_number].present?
      User.active.find_by(phone_number: permitted[:target_phone_number])&.bank_accounts&.active&.non_system&.first
    end
  end

  def render_new_with_error(message)
    @operation = @bank_account.outgoing_operations.new(operation_params.except(:destination_account_id))
    @user_accounts = current_user.bank_accounts.where.not(id: @bank_account.id)
    flash.now[:alert] = message
    render :new, status: :unprocessable_entity
  end

  def create_transfer
    destination_account = find_destination_account

    if destination_account.nil?
      return render_new_with_error(t("operations.create.destination_not_found"))
    end

    if destination_account == @bank_account
      return render_new_with_error(t("operations.create.same_account"))
    end

    Operation.transfer!(
      source_account: @bank_account,
      destination_account: destination_account,
      amount: operation_params[:amount],
      description: operation_params[:description]
    )

    redirect_to bank_account_path(@bank_account), notice: t("operations.create.success")
  end

  def create_withdrawal
    Operation.withdraw!(
      source_account: @bank_account,
      amount: operation_params[:amount],
      description: operation_params[:description]
    )

    redirect_to bank_account_path(@bank_account), notice: t("operations.create.withdrawal_success")
  end
end
