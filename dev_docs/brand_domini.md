# Multi‑dominio & Brand (schema semplice con `ListItem`)

brands -> https://chatgpt.com/c/68b58778-ed8c-8330-b52d-90d3d6cb4a3b



Questa guida spiega come gestire **più domini/brand** dentro un’unica app Rails usando **un solo modello**: `ListItem` con `type_item: "brand"` e un campo **`jsonb` `brand_meta`** per tutto il profilo del brand (domini, SEO, theming, ecc.).

---

## TL;DR

* Ogni brand è un `ListItem` (`type_item: "brand"`).
* I domini stanno in `brand_meta["domains"]` (array), con `brand_meta["primary_domain"]` come dominio canonico.
* A runtime si risolve il brand da `request.host` (oppure, su `flowpulse.org`, si può usare l’override via `Current.user.active_brand_list_item_id`).
* SEO/Theme/Font/Logo sono in `brand_meta` → letti da helper comuni.
* Per **subdomini** (es. `diario.markpostura.it`) condividi la sessione impostando la `session_store` con `domain: ".markpostura.it"`. **Tra TLD diversi** (es. `.org` vs `.it`) la sessione non è condivisibile.

---

## Modello dati

Aggiungi la colonna `jsonb` (se non l’hai già):

```ruby
add_column :list_items, :brand_meta, :jsonb, default: {}, null: false
add_index  :list_items, :brand_meta, using: :gin
```

**Schema consigliato di `brand_meta`:**

```jsonc
{
  "domains": ["markpostura.it", "www.markpostura.it", "diario.markpostura.it"],
  "primary_domain": "markpostura.it",
  "palette": {
    "--color-primary": "#1d4ed8",
    "--color-accent": "#f59e0b"
  },
  "logo": {
    "light_url": "/logos/markpostura.svg",
    "dark_url": "/logos/markpostura-dark.svg"
  },
  "fonts": {
    "family": "Inter",
    "css_url": "https://fonts.googleapis.com/css2?family=Inter:wght@400;600&display=swap"
  },
  "seo": {
    "title": "Mark Postura — PosturaCorretta",
    "description": "Metodo, corsi e strumenti per la postura.",
    "indexable": true,
    "robots": "index,follow"
  },
  "opengraph": { "image_url": "/og/markpostura.png" },
  "hreflang": { "it": "markpostura.it", "en": "markpostura.com" },
  "analytics": { "gtag": "G-XXXXXXX" }
}
```

> Puoi continuare a salvare i domini anche in `name` separati da spazi per retro‑compatibilità, ma il motore userà **solo** `brand_meta["domains"]`.

---

## Risoluzione brand dall’host (con override opzionale)

```ruby
# app/models/current.rb
class Current < ActiveSupport::CurrentAttributes
  attribute :brand_item, :brand_meta, :locale
end
```

```ruby
# app/controllers/concerns/brand_resolver.rb
module BrandResolver
  extend ActiveSupport::Concern
  included { before_action :set_current_brand }

  private
  def set_current_brand
    host = request.host.downcase

    from_host = Rails.cache.fetch("brand_by_host:#{host}", expires_in: 10.minutes) do
      ListItem.where(type_item: "brand").find do |b|
        doms = Array(b.brand_meta["domains"]).map(&:downcase)
        doms.include?(host) || doms.include?(host.sub(/\Awww\./, "")) || doms.include?("www.#{host}")
      end
    end

    from_user = if host == "flowpulse.org" && (bid = Current.user&.active_brand_list_item_id).present?
      ListItem.where(type_item: "brand", id: bid).first
    end

    Current.brand_item = from_user || from_host || ListItem.where(type_item: "brand").first
    Current.meta = Current.brand_item&.brand_meta || {}
    I18n.locale       = I18n.default_locale
    Current.locale    = I18n.locale
  end
end
```

```ruby
# app/controllers/application_controller.rb
class ApplicationController < ActionController::Base
  include BrandResolver

  def default_url_options
    host = Current.meta["primary_domain"] || request.host
    { host:, protocol: "https" }
  end
end
```

---

## SEO & Head helpers

```ruby
# app/helpers/brand_helper.rb
module BrandHelper
  def brand(name=nil)
    meta = Current.meta || {}
    name ? meta[name.to_s] : meta
  end

  def brand_title(page_title=nil)
    base = brand.dig("seo","title").presence || Current.brand_item&.title || "Flowpulse"
    page_title.present? ? "#{page_title} – #{base}" : base
  end

  def brand_description; brand.dig("seo","description").to_s; end
  def brand_robots; brand.dig("seo","indexable") == false ? "noindex,nofollow" : (brand.dig("seo","robots") || "index,follow"); end
  def brand_logo_url; brand.dig("logo","light_url"); end

  def brand_font_link_tag
    if (url = brand.dig("fonts","css_url")).present?
      tag.link(rel: "stylesheet", href: url)
    end
  end

  def hreflang_links
    map = brand("hreflang") || {}
    safe_join(map.map { |lang, dom| tag.link(rel: "alternate", hreflang: lang, href: url_for(host: dom)) })
  end

  def og_tags
    image = brand.dig("opengraph","image_url")
    safe_join([
      tag.meta(property:"og:title", content: brand_title),
      tag.meta(property:"og:description", content: brand_description),
      (tag.meta(property:"og:image", content: image) if image),
      tag.meta(name: "twitter:card", content: "summary_large_image")
    ].compact)
  end
end
```

**Esempio `<head>`**

```erb
<title><%= brand_title(yield(:page_title)) %></title>
<meta name="description" content="<%= brand_description %>">
<meta name="robots" content="<%= brand_robots %>">
<link rel="canonical" href="<%= request.original_url %>">
<%= hreflang_links %>
<%= og_tags %>
<%= brand_font_link_tag %>
<link rel="icon" href="/favicon.ico">
<link rel="apple-touch-icon" href="/apple-touch-icon.png">
```

---

## Robots & Sitemap brand-aware

**routes**

```ruby
get "/robots.txt",  to: "seo#robots"
get "/sitemap.xml", to: "seo#sitemap", defaults: { format: :xml }
```

**controller**

```ruby
class SeoController < ApplicationController
  def robots
    indexable = Current.meta.dig("seo","indexable") != false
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
    @projects = ListItem.where(type_item: "project", parent_id: Current.brand_item&.id) # adatta al tuo schema
  end
end
```

**view** `app/views/seo/sitemap.xml.builder`

```ruby
xml.instruct! :xml, version: "1.0", encoding: "UTF-8"
xml.urlset xmlns: "http://www.sitemaps.org/schemas/sitemap/0.9" do
  xml.url do
    xml.loc root_url(host: @host)
    xml.changefreq "daily"
    xml.priority "0.9"
  end
  @projects.find_each do |p|
    xml.url do
      xml.loc project_url(p, host: @host)
      xml.changefreq "weekly"
      xml.priority "0.6"
    end
  end
end
```

---

## Sessione & login su più (sub)domini

* **Condivisione cookie** è possibile **solo tra subdomini dello stesso TLD**: es. `.markpostura.it` → valido per `www.markpostura.it` e `diario.markpostura.it`.
* **Non è possibile** condividere cookie tra `flowpulse.org` e `markpostura.it`.
* Imposta la `session_store` con dominio dinamico per i brand che hanno subdomini:

```ruby
# config/initializers/session_store.rb
Rails.application.config.session_store :cookie_store, key: "_fp_session", secure: true, same_site: :lax, domain: lambda { |req|
  h = req.host
  if h.ends_with?(".markpostura.it")
    ".markpostura.it"
  elsif h.ends_with?(".flowpulse.org")
    ".flowpulse.org"
  else
    h # default: cookie legato all'host esatto
  end
}
```

* Evita redirect cross‑domain **imprevisti** dopo il login; usa sempre l’host corrente: `root_url(host: request.host)`.
* Con Turbo, preferisci redirect **303 See Other** dopo POST di login per evitare ritorni alla pagina di login dalla cache.
* Disattiva la cache Turbo sulla pagina di login:

```erb
<meta name="turbo-cache-control" content="no-cache">
```

---

## Override su `flowpulse.org`

Se vuoi che su `flowpulse.org` l’utente scelga un brand “attivo”:

* salva l’`id` del brand in `users.active_brand_list_item_id`;
* nel resolver, se `host == "flowpulse.org"` e quel campo è presente, usa **quello** al posto del brand da host.

---

## Check‑list rapida

1. `brand_meta["domains"]` include **tutti** i domini/ subdomini.
2. `brand_meta["primary_domain"]` è l’apex canonico.
3. `session_store` con dominio `".miodominio.tld"` per i brand che usano subdomini.
4. `default_url_options` forza `host:` al dominio corrente o al `primary_domain` **compatibile** con il cookie.
5. Pagina login con `<meta name="turbo-cache-control" content="no-cache">` e redirect con **303**.
6. `robots.txt` e `sitemap.xml` brand‑aware.

---

## Note deploy (Hatchbox)

* Aggiungi **tutti i domini** (e `www`) alla stessa app.
* Punta i DNS all’IP del server; abilita SSL per ciascun dominio.
* Se vuoi redirect `www → apex`, fallo dal pannello (oppure regola Nginx custom).

---

## Pitfall comuni

* **Stai su login dopo auth**: spesso è un redirect verso un dominio diverso senza cookie valido, oppure Turbo ripristina la pagina dalla cache.
* **Meta/SEO non coerenti**: `title` > 60 o `description` > 160; mancanza di `canonical`/`hreflang`.
* **Asset del brand** mancanti: `logo.light_url` o `fonts.css_url` non impostati.


# da risolvere quando ti loggi su un dominio .markpostura.com loggarti anche su diario.markpostura.com

esempio gem "public_suffix", "~> 5.0"

oppure: 
````rb
# config/initializers/session_store.rb
Rails.application.config.session_store :cookie_store, key: "_fp_session", secure: true, same_site: :lax,
  domain: ->(req) {
    h = req.host
    if h.ends_with?(".markpostura.it")
      ".markpostura.it"
    elsif h.ends_with?(".flowpulse.org")
      ".flowpulse.org"
    else
      h
    end
  }
`````

