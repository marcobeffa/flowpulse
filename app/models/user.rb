class User < ApplicationRecord
  has_secure_password
  has_secure_token :session_token
  has_many :sessions, dependent: :delete_all
  has_many :list_items, dependent: :nullify

  normalizes :email_address, with: ->(e) { e.to_s.strip.downcase }

  validates :email_address,
            presence: true,
            uniqueness: true,
            format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :session_token, presence: true, uniqueness: true
  validates :tel, uniqueness: { scope: :prefix_tel }, allow_blank: true

  def full_name
    [ first_name, last_name ].compact_blank.join(" ")
  end

  def magic_login_token(expires_in: 30.minutes)
    signed_id(purpose: :magic_login, expires_in:)
  end

  def rotate_session!
    regenerate_session_token
    update_columns(last_sign_in_at: Time.current,
                   sign_in_count: (sign_in_count || 0) + 1)
  end

  # Boolean già usabile
  def admin?
    admin
  end
end
