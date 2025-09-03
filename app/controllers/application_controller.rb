class ApplicationController < ActionController::Base
  include Authentication
  include BrandResolver
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern
  # 1) La sessione DEVE essere settata prima di BrandResolver/authenticate
  #    -> usa :prepend_before_action


  def default_url_options
    # Non forzare il dominio del brand: usa l’host corrente,
    # così il cookie resta valido (specie in dev / subdomini).
    {
      host: request.host_with_port,
      protocol: request.ssl? ? "https" : "http"
    }
  end
end
