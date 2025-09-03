# app/controllers/admin/active_brands_controller.rb
class Admin::ActiveBrandsController < ApplicationController
  before_action :require_admin!

  def update
    brand = ListItem.find_by(id: params[:list_item_id], type_item: "brand")
    unless brand
      return redirect_back fallback_location: root_url, alert: "Brand non valido.", status: :see_other
    end

    # Se vuoi vincolare ai brand sottoscritti per i non-admin: fallo altrove.
    Current.user.update!(active_brand_list_item_id: brand.id)

    # Restiamo su flowpulse.org: il BrandResolver userà l’override dell’utente
    redirect_to list_items_path
  end

  private

  def require_admin!
    unless Current.user&.admin?
      redirect_to root_url(host: request.host), alert: "Solo admin.", status: :see_other
    end
  end
end
