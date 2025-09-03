# app/controllers/concerns/brand_resolver.rb
module BrandResolver
  extend ActiveSupport::Concern

  included { before_action :set_current_brand }

  private

  def set_current_brand
    host = request.host.downcase

    # 1) risolvi da URL
    from_host = Rails.cache.fetch("brand_by_host:#{host}", expires_in: 10.minutes) do
      ListItem.where(type_item: "brand").find do |b|
        doms = Array(b.meta["domains"]).map(&:downcase)
        doms.include?(host) || doms.include?(host.sub(/\Awww\./, "")) || doms.include?("www.#{host}")
      end
    end

    # 2) override su flowpulse.org se utente ha scelto un brand
    from_user = if host == "flowpulse.org" && (bid = Current.user&.active_brand_list_item_id).present?
      ListItem.where(type_item: "brand", id: bid).first
    end

    item = from_user || from_host || ListItem.where(type_item: "brand").find_by(slug: "flowpulse") || ListItem.where(type_item: "brand").first
    Current.brand_item = item

    meta = item&.meta.presence || {}
    # 3) fallback YAML in dev o se host è localhost
    if Rails.env.development? || host =~ /\Alocalhost|127\.0\.0\.1\z/
      meta = BrandYamlLoader.load("flowpulse").merge(meta) # YAML come base, DB come override
    end

    Current.meta = meta
    I18n.locale = I18n.default_locale
    Current.locale = I18n.locale
  end
end
