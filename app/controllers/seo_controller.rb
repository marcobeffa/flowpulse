# app/controllers/seo_controller.rb
class SeoController < ApplicationController
  def robots
    indexable = Current.meta.dig("seo", "indexable") != false
    content = +"User-agent: *\n"
    if indexable
      content << "Allow: /\nSitemap: https://#{Current.meta["primary_domain"] || request.host}/sitemap.xml\n"
    else
      content << "Disallow: /\n"
    end
    render plain: content, content_type: "text/plain"
  end

  def sitemap
    @host = Current.meta["primary_domain"] || request.host
    @projects = ListItem.where(type_item: "project", parent_id: Current.brand_item&.id) # adatta allo tuo schema
    render layout: false
  end
end
