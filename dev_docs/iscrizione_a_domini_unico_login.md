# Accesso multi‑brand per l’utente (BrandSubscription + SSO)

Questo documento descrive un approccio **semplice e scalabile** per permettere a un utente di usare più brand nella stessa app Rails, mantenendo il DB unico e l’esperienza coerente.

* **Join model**: `BrandSubscription` (quali brand seguo/uso)
* **Brand attivo**: `users.active_brand_list_item_id` (selezione corrente)
* **SSO tra domini diversi**: link firmato (`signed_id`) → login one‑click su ogni dominio
* **Resolver**: ordine chiaro di scelta del brand (override su flowpulse.org, host altrimenti)

> ✅ **Si può introdurre anche in un secondo momento** (vedi piano “Fase 0 → Fase 3” in fondo). Non rompe lo schema attuale.

---

## 1) Schema dati

### Migrazione

```ruby
# db/migrate/XXXX_create_brand_subscriptions.rb
class CreateBrandSubscriptions < ActiveRecord::Migration[7.2]
  def change
    create_table :brand_subscriptions do |t|
      t.references :user,      null: false, foreign_key: true
      t.references :list_item, null: false, foreign_key: true # deve essere un brand
      t.integer :status, null: false, default: 0              # 0=subscribed, 1=muted, 2=blocked (opzionale)
      t.boolean :favorite, null: false, default: false
      t.timestamps
    end

    add_index :brand_subscriptions, [:user_id, :list_item_id], unique: true
  end
end
```

> `list_item` punta a `ListItem` con `type_item: "brand"`.

### Modelli

```ruby
# app/models/brand_subscription.rb
class BrandSubscription < ApplicationRecord
  belongs_to :user
  belongs_to :list_item

  enum :status, { subscribed: 0, muted: 1, blocked: 2 }

  validate :must_point_to_brand
  def must_point_to_brand
    errors.add(:list_item, "must be a brand") unless list_item&.type_item == "brand"
  end
end
```

```ruby
# app/models/user.rb
class User < ApplicationRecord
  has_many :brand_subscriptions, dependent: :destroy
  has_many :subscribed_brands, through: :brand_subscriptions, source: :list_item

  belongs_to :active_brand, class_name: "ListItem", optional: true,
             foreign_key: :active_brand_list_item_id

  def set_active_brand!(brand)
    raise "not subscribed" unless subscribed_brands.exists?(id: brand.id)
    update!(active_brand_list_item_id: brand.id)
  end
end
```

---

## 2) Resolver del brand (ordine di scelta)

Pseudocodice dentro il tuo `BrandResolver`:

```ruby
if request.host == "flowpulse.org" && Current.user
  Current.brand_item = Current.user.active_brand ||
                       Current.user.subscribed_brands.first ||
                       brand_from_host ||
                       fallback_flowpulse
else
  Current.brand_item = brand_from_host || fallback_flowpulse
end

Current.meta = Current.brand_item&.brand_meta || {}
```

Dove `brand_from_host` trova il brand i cui domini in `brand_meta["domains"]` matchano `request.host`.

> Mantieni i redirect post‑login **sullo stesso host** e con **`status: :see_other`** per evitare cache Turbo.

---

## 3) SSO tra domini diversi (link firmato)

I cookie **non** possono essere condivisi tra domini diversi (`.org` vs `.it`). Usa un endpoint `/sso` valido su **ogni** dominio, con link firmato che logga l’utente al volo.

### Rotta

```ruby
# config/routes.rb
get "/sso", to: "sso#consume"
```

### Controller

```ruby
# app/controllers/sso_controller.rb
class SsoController < ApplicationController
  allow_unauthenticated_access only: :consume

  def consume
    if (user = User.find_signed(params[:uid], purpose: sso_purpose))
      start_new_session_for user
      redirect_to root_url(host: request.host), status: :see_other
    else
      redirect_to new_session_path, alert: "Link scaduto.", status: :see_other
    end
  end

  private
  def sso_purpose
    "sso-v1" # opzionale: versiona per rotazioni future
  end
end
```

### Emissione del link (in una view qualsiasi)

```erb
<% uid = Current.user.signed_id(purpose: "sso-v1", expires_in: 2.minutes) %>
<%= link_to "Apri MarkPostura", "https://markpostura.it/sso?uid=#{uid}" %>
```

**Sicurezza**

* `expires_in` breve (1–5 minuti)
* `purpose` dedicato (es. `"sso-v1"`)
* Entra **solo** via HTTPS.

---

## 4) Redirect & Sessione

### Post‑login

```ruby
# app/controllers/sessions_controller.rb
redirect_to(after_authentication_url_same_host, status: :see_other)
```

```ruby
def after_authentication_url_same_host
  url = session.delete(:return_to).presence || root_url
  URI.parse(url).tap do |u|
    u.scheme = request.ssl? ? "https" : "http"
    u.host   = request.host
    u.port   = request.optional_port
  end.to_s
rescue URI::InvalidURIError
  root_url(host: request.host, port: request.optional_port)
end
```

### Turbo login page

Nella view della login:

```erb
<meta name="turbo-cache-control" content="no-cache">
```

### Session store (opzionale SSO tra subdomini)

Se vuoi condividere la sessione **tra subdomini dello stesso brand**:

```ruby
# Gemfile
gem "public_suffix", "~> 5.0"
```

```ruby
# config/initializers/session_store.rb
require "public_suffix"
Rails.application.config.session_store :cookie_store,
  key: "_fp_session",
  secure: Rails.env.production?,
  same_site: :lax,
  domain: ->(req) {
    host = req.host
    return nil if host =~ /localhost|\.local/
    PublicSuffix.domain(host).then { |registrable| ".#{registrable}" } rescue nil
  }
```

> Se **non** ti serve SSO tra subdomini, evita proprio `domain:` (meno complessità).

---

## 5) UI: picker dei brand e subscribe

* **Picker** (solo su `flowpulse.org`): elenco `Current.user.subscribed_brands`; click → `user.set_active_brand!(brand)`; redirect a `root_url(host: request.host)`.
* **Subscribe/Unsubscribe**: crea/elimina `BrandSubscription` (regole a tua scelta: libera, invito, pagamento, ecc.).

Esempio minimal nel controller:

```ruby
class BrandSubscriptionsController < ApplicationController
  def create
    brand = ListItem.find(params[:list_item_id])
    Current.user.brand_subscriptions.find_or_create_by!(list_item: brand)
    redirect_to brands_path, notice: "Sottoscritto"
  end

  def destroy
    sub = Current.user.brand_subscriptions.find(params[:id])
    sub.destroy!
    redirect_to brands_path, notice: "Non segui più il brand"
  end
end
```

---

## 6) Piano di adozione “anche dopo” (senza rompere nulla)

**Fase 0 – Ora (nessun impatto)**

* Mantieni tutto com’è (brand da host / `active_brand_list_item_id`).
* Aggiungi **solo** le migrazioni e i modelli `BrandSubscription` (inerti finché non usati).

**Fase 1 – Backfill soft**

* Al primo login, se l’utente non ha sottoscrizioni, aggiungi automaticamente il brand dell’host corrente:

  ```ruby
  # after login
  Current.user.brand_subscriptions.find_or_create_by!(list_item: Current.brand_item)
  ```
* (Opzionale) se `active_brand_list_item_id` è presente, assicurati che esista la relativa sottoscrizione.

**Fase 2 – Resolver aggiornato**

* Modifica `BrandResolver` per preferire `active_brand`/`first subscribed` su `flowpulse.org`.

**Fase 3 – SSO**

* Aggiungi route `/sso` e il link firmato nei punti di switch dominio.

Rollback semplice: puoi ignorare le sottoscrizioni (non bloccano il flusso attuale).

---

## 7) Test & QA

* Login su `localhost` → redirect 303 a `/` sullo **stesso host**.
* Login su `markpostura.it` → cookie presente, resti su `markpostura.it`.
* Switch dominio con `/sso?uid=...` → utente autenticato su nuovo dominio.
* Se `active_brand_list_item_id` non è sottoscritto → errore e messaggio chiaro.
* Verifica che la login page non venga riproposta (Turbo cache disattivata, 303 attivo).

---

## 8) Note

* Permessi/ruoli rimangono **separati** da questo join: qui memorizzi solo “quali brand seguo/uso”.
* SEO/brand meta restano in `ListItem.brand_meta` (vedi `brand_domini.md`).
* Evita redirect post‑login verso host diversi.
