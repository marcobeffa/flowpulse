# SEO & AI Readability – Flowpulse / PosturaCorretta
**Versione v1.0 – pronta da copiare e adattare.**  
Questo file spiega **cosa** mettere e **come** metterlo in Rails per SEO moderna e “lettura” da parte delle AI.

---

## Sommario
- [Obiettivi](#obiettivi)
- [Dati di brand (meta)](#dati-di-brand-meta-jsonb)
- [Partial `<head>` brand-aware (ERB)](#partial-head-brand-aware-erb)
- [JSON-LD (Structured Data)](#json-ld-structured-data)
  - [Organization](#organization)
  - [WebSite + SearchAction](#website--searchaction)
  - [BreadcrumbList](#breadcrumblist)
  - [Article / BlogPosting](#article--blogposting)
  - [Course (per corsi/programmi)](#course-per-corsiprogrammi)
- [robots.txt & sitemap.xml per brand](#robotstxt--sitemapxml-per-brand)
- [Open Graph / Twitter](#open-graph--twitter)
- [Immagini richieste (dimensioni)](#immagini-richieste-dimensioni)
- [Override meta per pagina](#override-meta-per-pagina)
- [Checklist “nuova pagina”](#checklist-nuova-pagina)
- [Performance & UX (segnali SEO)](#performance--ux-segnali-seo)
- [Validazione rapida](#validazione-rapida)

---

## Obiettivi
1. **Un solo codice**, più **brand/domìni** (soft multi-tenant).
2. Meta tag, OG e JSON-LD **coerenti per brand** e **sovrascrivibili per pagina**.
3. **robots/sitemap** separati per ogni dominio.
4. **Immagini** standardizzate e generabili via task.

---

## Dati di brand (`metaB)
Imposta i campi chiave per SEO e theming.

```json
{
  "domains": ["flowpulse.org", "www.flowpulse.org"],
  "primary_domain": "flowpulse.org",
  "palette": {"--color-primary":"#0ea5e9","--color-accent":"#f59e0b"},
  "logo": {"light_url":"/brands/flowpulse/logo.light.svg","dark_url":"/brands/flowpulse/logo.dark.svg"},
  "fonts": {"family":"Inter","css_url":"https://fonts.googleapis.com/css2?family=Inter:wght@400;600&display=swap"},
  "favicon": {"ico":"/brands/flowpulse/favicons/favicon.ico","svg":"/brands/flowpulse/favicons/favicon.svg","apple_touch":"/brands/flowpulse/favicons/apple-touch-icon.png"},
  "opengraph": {"image_url":"/brands/flowpulse/favicons/og-image.jpg"},
  "hreflang": {"en":"flowpulse.org","it":"flowpulse.it"},
  "seo": {
    "title": "Flowpulse — Academy & Tools",
    "description": "Corsi, percorsi e strumenti per imprenditori e benessere.",
    "robots": "index,follow",
    "indexable": true
  },
  "analytics": {"gtag":"G-XXXXXXX"}
}
```

> Nota: mantieni **title ≤ 60** caratteri, **description ≤ 160**.

---

## Partial `<head>` brand-aware (ERB)

```erb
<!-- app/views/shared/_head.html.erb -->
<title><%= content_for(:title).presence || brand_title %></title>
<meta name="description" content="<%= content_for(:meta_description).presence || brand_description %>">
<meta name="robots" content="<%= brand_robots %>">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="apple-mobile-web-app-capable" content="yes">
<meta name="mobile-web-app-capable" content="yes">
<%= csrf_meta_tags %>
<%= csp_meta_tag %>

<link rel="canonical" href="<%= request.original_url %>">
<%= hreflang_links %>
<%= og_tags %>

<!-- JSON-LD: Organization -->
<script type="application/ld+json">
<%= {
  "@context": "https://schema.org",
  "@type": "Organization",
  "name": (Current.brand_item&.title || brand_title),
  "url": "https://#{Current.metaary_domain'] || request.host}",
  "logo": brand_logo_url
}.to_json.html_safe %>
</script>

<%= yield :head %>

<%# PWA/Icons %>
<link rel="icon" href="<%= brand.dig('favicon','svg') || '/icon.svg' %>" type="image/svg+xml">
<link rel="icon" href="<%= brand.dig('favicon','ico') || '/favicon.ico' %>">
<link rel="apple-touch-icon" href="<%= brand.dig('favicon','apple_touch') || '/apple-touch-icon.png' %>">
<link rel="mask-icon" href="<%= brand.dig('safari','pinned_tab') %>" color="<%= brand_var('--color-primary','#0ea5e9') %>">
<meta name="theme-color" content="<%= brand_var('--color-primary','#0ea5e9') %>">

<%= brand_font_link_tag %>
<%= stylesheet_link_tag :app, "data-turbo-track": "reload" %>
<%= javascript_importmap_tags %>
```

---

## JSON-LD (Structured Data)

### Organization
Già incluso nel `<head>` sopra. Aggiungi campi opzionali:

```erb
<script type="application/ld+json">
<%= {
  "@context": "https://schema.org",
  "@type": "Organization",
  "name": (Current.brand_item&.title || brand_title),
  "url": "https://#{Current.metaary_domain'] || request.host}",
  "logo": brand_logo_url,
  "sameAs": ["https://www.youtube.com/@PosturaCorretta","https://www.instagram.com/markpostura"]
}.to_json.html_safe %>
</script>
```

### WebSite + SearchAction
```erb
<script type="application/ld+json">
<%= {
  "@context": "https://schema.org",
  "@type": "WebSite",
  "url": "https://#{Current.meta['primary_domain'] || request.host}",
  "potentialAction": {
    "@type": "SearchAction",
    "target": "https://#{Current.meta['primary_domain'] || request.host}/search?q={query}",
    "query-input": "required name=query"
  }
}.to_json.html_safe %>
</script>
```

### BreadcrumbList
Inseriscilo nelle pagine con breadcrumb (mostra la posizione nella gerarchia).

```erb
<script type="application/ld+json">
<%= {
  "@context": "https://schema.org",
  "@type": "BreadcrumbList",
  "itemListElement": [
    { "@type": "ListItem", "position": 1, "name": "Home", "item": root_url },
    { "@type": "ListItem", "position": 2, "name": content_for(:breadcrumb_section) || "Sezione", "item": request.base_url + request.path }
  ]
}.to_json.html_safe %>
</script>
```

### Article / BlogPosting
Usalo per articoli o guide.

```erb
<script type="application/ld+json">
<%= {
  "@context": "https://schema.org",
  "@type": "BlogPosting",
  "headline": content_for(:title) || brand_title,
  "description": content_for(:meta_description),
  "image": brand.dig("opengraph","image_url"),
  "author": { "@type": "Person", "name": "Mark Postura" },
  "publisher": { "@type": "Organization", "name": Current.brand_item&.title, "logo": { "@type":"ImageObject", "url": brand_logo_url } },
  "datePublished": (defined?(@post) && @post.respond_to?(:published_at) ? @post.published_at&.iso8601 : nil),
  "dateModified": (defined?(@post) && @post.respond_to?(:updated_at) ? @post.updated_at&.iso8601 : nil),
  "mainEntityOfPage": request.original_url
}.compact.to_json.html_safe %>
</script>
```

### Course (per corsi/programmi)
Perfetto per **Igiene Posturale**, moduli, capitoli.

```erb
<script type="application/ld+json">
<%= {
  "@context": "https://schema.org",
  "@type": "Course",
  "name": content_for(:title) || "Igiene Posturale",
  "description": content_for(:meta_description) || "Percorso base PosturaCorretta.",
  "provider": {
    "@type": "Organization",
    "name": Current.brand_item&.title,
    "sameAs": "https://#{Current.metaary_domain'] || request.host}"
  }
}.to_json.html_safe %>
</script>
```

---

## robots.txt & sitemap.xml per brand

### routes
```ruby
get "/robots.txt",  to: "seo#robots"
get "/sitemap.xml", to: "seo#sitemap", defaults: { format: :xml }
```

### controller
```ruby
class SeoController < ApplicationController
  def robots
    indexable = Current.metaseo","indexable") != false
    content = +"User-agent: *\n"
    if indexable
      content << "Allow: /\n"
      content << "Sitemap: https://#{Current.metaary_domain'] || request.host}/sitemap.xml\n"
    else
      content << "Disallow: /\n"
    end
    render plain: content, content_type: "text/plain"
  end

  def sitemap
    @host = Current.meta["primary_domain"] || request.host
    @projects = ListItem.where(type_item: "project", parent_id: Current.brand_item&.id)
    render layout: false
  end
end
```

### view `app/views/seo/sitemap.xml.builder`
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

## Open Graph / Twitter
Incluso nel partial `og_tags`, ma ricorda:  
- **og:title** = `<title>` della pagina.  
- **og:description** = `meta description`.  
- **og:image** = 1200×630 JPG ≤ 1 MB.  
- Aggiungi `<meta name="twitter:card" content="summary_large_image">`.

---

## Immagini richieste (dimensioni)
- **OG**: `1200×630` (JPG).  
- **Apple Touch Icon**: `180×180` (PNG).  
- **Favicon**: `.ico` (16/32/48) + `.svg`.  
- **PWA**: `192×192`, `512×512`, `512×512 maskable` (PNG).  
- **Logo**: SVG preferito + PNG 1024×1024 per raster.

> Usa il task di generazione asset per evitare errori di dimensione/peso.

---

## Override meta per pagina
Nel template della pagina:

```erb
<% content_for :title, "Titolo pagina" %>
<% content_for :meta_description, "Descrizione sintetica (≤160 char)." %>

<% content_for :head do %>
  <meta property="og:image" content="/og/specifica-pagina.jpg">
  <%# JSON-LD specifico (Article, Course, ecc.) %>
<% end %>
```

---

## Checklist “nuova pagina”
- [ ] **Title** unico (≤ 60).  
- [ ] **Meta description** (≤ 160).  
- [ ] **Canonical** corretto.  
- [ ] **H1** singolo, struttura H2/H3 pulita.  
- [ ] **OG image** pertinente (1200×630).  
- [ ] **JSON-LD** corretto (Article / Course / Organization).  
- [ ] **Link interni** (breadcrumb + CTA).  
- [ ] **Immagini** con `alt`.  
- [ ] **robots** coerente (noindex su bozze).  
- [ ] **Velocità** ok (LCP < 2.5s, CLS < 0.1).  

---

## Performance & UX (segnali SEO)
- **Lazy-load** immagini (`loading="lazy"`) e dimensioni width/height.  
- **Preload** font critici (solo se self-hosted); usa `display=swap`.  
- **Cache** statici (Nginx/Hatchbox) e compressione (gzip/brotli).  
- **Mobile-first**: viewport, tap targets, contrasto colori.  
- **404/410** pulite con link utili (migliora crawl).  

---

## Validazione rapida
- **Rich Results Test** (Google) per JSON-LD.  
- **Lighthouse** (Chrome DevTools): Performance, SEO.  
- **URL Inspection** (Search Console) per indicizzazione.  
- **Open Graph Debugger** (Facebook), **Card Validator** (Twitter).

---

**Note**  
- Evita meta duplicati; un solo set per pagina.  
- Per ambienti di staging metti `indexable: false` in `meta.seo`.  
- Per domini multi-lingua usa `hreflang` per ogni variante.
