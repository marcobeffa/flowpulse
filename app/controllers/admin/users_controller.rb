# app/controllers/admin/users_controller.rb
class Admin::UsersController < ApplicationController
  before_action :verify_admin
  # TODO: aggiungi un controllo di ruolo admin se necessario

  def index
    @users = User.order(:email_address)
  end

  def new
    @user = User.new
  end

  def create
    pwd  = SecureRandom.base58(14)
    @user = User.new(user_params.merge(password: pwd, password_confirmation: pwd))
   if @user.save
      token = @user.magic_login_token
      flash[:notice] = "Utente creato. Password temporanea generata. Link rapido: #{magic_login_url(token: token)}"
      redirect_to admin_users_path
   else
      render :new, status: :unprocessable_entity
   end
  end

  private

  def verify_admin
    return if Current.user&.admin?

   redirect_to root_path, alert: "Non autorizzato."
  end

  def user_params
    params.require(:user).permit(:email_address, :first_name, :last_name, :prefix_tel, :tel)
  end
end
