# frozen_string_literal: true

class SessionsController < ApplicationController
  skip_before_action :authenticate_user, only: [ :new, :create ]

  before_action :redirect_if_authenticated, only: [ :new, :create ]
  def new
  end

  def create
    @email = auth_params[:email]
    user = User.find_by(email: auth_params[:email])

    unless user&.authenticate(auth_params[:password])
      flash.now[:alert] = t("sessions.create.invalid_credentials")
      render :new, status: :unprocessable_content
      return
    end

    if user.active?
      reset_session
      session[:user_id] = user.id
      redirect_to bank_accounts_path
    else
      flash.now[:alert] = t("sessions.create.inactive_account")
      render :new, status: :unprocessable_content
    end
  end

  def destroy
    reset_session
    redirect_to root_path, notice: t("sessions.destroy.logged_out")
  end

  private

  def auth_params
    params.permit(:email, :password).tap do |permitted|
      permitted[:email] = permitted[:email].to_s.strip.downcase
    end
  end
end
