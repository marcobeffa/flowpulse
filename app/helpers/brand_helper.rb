# app/helpers/brand_helper.rb
module BrandHelper
  def brand(name = nil)
    meta = Current.meta || {}
    name ? meta[name.to_s] : meta
  end

  def brand_var(key, fallback = nil)
    (brand("palette") || {})[key.to_s] || fallback
  end

  def brand_title(page_title = nil)
    base = brand.dig("seo", "title").presence || Current.brand_item&.title || "Flowpulse"
    page_title.present? ? "#{page_title} – #{base}" : base
  end

  def brand_description
    brand.dig("seo", "description").presence || ""
  end

  def brand_robots
    if brand.dig("seo", "indexable") == false
      "noindex,nofollow"
    else
      brand.dig("seo", "robots").presence || "index,follow"
    end
  end

  def brand_logo_url
    brand.dig("logo", "light_url")
  end

  def brand_font_link_tag
    if (url = brand.dig("fonts", "css_url")).present?
      tag.link(rel: "stylesheet", href: url)
    end
  end

  def hreflang_links
    map = brand("hreflang") || {}
    safe_join(map.map { |lang, dom|
      tag.link(rel: "alternate", hreflang: lang, href: url_for(host: dom))
    })
  end

  def og_tags
    image = brand.dig("opengraph", "image_url")
    safe_join([
      tag.meta(property: "og:title", content: brand_title),
      tag.meta(property: "og:description", content: brand_description),
      (tag.meta(property: "og:image", content: image) if image),
      tag.meta(name: "twitter:card", content: "summary_large_image")
    ].compact)
  end
    def admin_brand_options
    # per admin: tutti i brand; se preferisci, limita a subscribed_brands
    ListItem.where(type_item: "brand").order(:id)
  end
end
