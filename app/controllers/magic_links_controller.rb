class MagicLinksController < ApplicationController
  allow_unauthenticated_access only: :show

  def show
    if Current.user
      redirect_to admin_users_path, notice: "Sei già loggato."
      return
    end

    user = User.find_signed!(params[:token], purpose: :magic_login)
    start_new_session_for(user)
    user.rotate_session!
    redirect_to admin_users_path, notice: "Accesso effettuato."
  rescue ActiveSupport::MessageVerifier::InvalidSignature
    redirect_to new_session_path, alert: "Link non valido o scaduto."
  end
  def magic_login_token
    signed_id(purpose: :magic_login, expires_in: 30.minutes)
  end
end
