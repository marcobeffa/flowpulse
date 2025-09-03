# app/helpers/admin/users_helper.rb
module Admin::UsersHelper
  def whatsapp_number_for(user)
    num = [ user.prefix_tel, user.tel ].compact.join
    num.gsub(/\D/, "") # solo cifre
  end

  def magic_login_link_for(user)
    token = user.magic_login_token
    magic_login_url(token: token)
  end

  def whatsapp_text_for(link)
    ERB::Util.url_encode("Clicca per accedere: #{link}")
  end
end
