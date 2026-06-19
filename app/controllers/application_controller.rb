class ApplicationController < ActionController::Base
  before_action :authenticate_user

  helper_method :current_user, :user_signed_in?
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  private

  def current_user
    @current_user ||= User.find_by(id: session[:user_id])
  end

  def authenticate_user
    return if current_user&.active?

    session[:user_id] = nil
    redirect_to new_session_path, alert: t("authentication.required")
  end

  def user_signed_in?
    current_user&.active?
  end

  def redirect_if_authenticated
    redirect_to bank_accounts_path if user_signed_in?
  end

  def page_params
    params.permit(:page)
  end
end
