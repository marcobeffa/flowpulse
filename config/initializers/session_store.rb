# config/initializers/session_store.rb
require "public_suffix"
Rails.application.config.session_store :cookie_store,
  key: "_fp_session",
  secure: Rails.env.production?,
  same_site: :lax,
  domain: ->(req) {
    host = req.host
    return nil if host =~ /localhost|\.local/ # host-only in dev
    PublicSuffix.domain(host).then { |registrable| ".#{registrable}" } rescue nil
  }
