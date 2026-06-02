# frozen_string_literal: true

class UsersController < ApplicationController
  before_action :authenticate_user, only: [ :show, :edit, :update, :destroy ]
  before_action :redirect_if_authenticated, only: [ :create ]
  def new
    @user = User.new
  end

  def create
    @user = User.new(user_params)

    if @user.save
      session[:user_id] = @user.id
      redirect_to bank_accounts_path, notice: t("users.create.register_success")
    else
      render :new, status: :unprocessable_entity
    end
  end

  def show
  end

  def update
    @user = current_user

    if @user.update(user_params_for_update)
      broadcast_profile_update
      redirect_to user_path(@user), notice: t("users.update.success")
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def edit
    @user = current_user
  end

  def destroy
    current_user.update!(status: "inactive")
    session[:user_id] = nil
    redirect_to root_path
  end

  private

  def broadcast_profile_update
    Turbo::StreamsChannel.broadcast_update_to(
      [ current_user, :profile ],
      target: ActionView::RecordIdentifier.dom_id(current_user, :profile),
      partial: "users/profile",
      locals: { user: current_user }
    )
  end

  def user_params
    params.require(:user).permit(
      :name,
      :address,
      :phone_number,
      :email,
      :password,
      :password_confirmation
    )
  end

  def user_params_for_update
    attrs = user_params
    return attrs unless attrs[:password].blank?

    attrs.except(:password, :password_confirmation)
  end
end
