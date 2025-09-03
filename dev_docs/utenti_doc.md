# 👥 Gestione Utenti – Prototipo Rails 8

In questo prototipo **gli utenti non si registrano da soli**.  
La creazione avviene **solo da parte di un admin**, che inserisce i dati e genera credenziali o un link magico per il login.

---

## 1. Creazione utente (solo admin)

### Flusso
1. Admin compila i dati minimi dell’utente (`email_address`, `first_name`, `last_name`, `prefix_tel`, `tel`).
2. Il sistema genera una **password temporanea**.
3. L’utente viene salvato nel database.
4. Viene generato un **magic link** valido per 30 minuti.
5. Admin riceve un messaggio di conferma con la password temporanea e l’URL rapido.

### Controller
```ruby
def create
  pwd  = SecureRandom.base58(14)
  @user = User.new(user_params.merge(password: pwd, password_confirmation: pwd))

  if @user.save
    token = @user.magic_login_token
    flash[:notice] = "Utente creato. Password temporanea generata. Link rapido: #{magic_login_url(token: token)}"
    redirect_to admin_users_path
  else
    render :new, status: :unprocessable_entity
  end
end
```

---

## 2. Magic link

### Generazione
Nel modello `User`:
```ruby
def magic_login_token(expires_in: 30.minutes)
  signed_id(purpose: :magic_login, expires_in:)
end
```

### Utilizzo
- URL generato, es:
  ```
  http://localhost:3000/magic/eyJfcmFpbHMiOn...
  ```
- Quando l’utente apre il link:
  - Rails verifica la firma (`find_signed!`).
  - L’utente viene loggato senza password.
  - La sessione viene aggiornata con `rotate_session!`.

### Via WhatsApp
Precompilazione messaggio:
```erb
<% token = @user.magic_login_token %>
<% text  = ERB::Util.url_encode("Clicca per accedere: #{magic_login_url(token: token)}") %>
<%= link_to "Invia via WhatsApp",
            "https://wa.me/#{@user.prefix_tel}#{@user.tel}?text=#{text}" %>
```

---

## 3. Campi principali tabella `users`

| Colonna                   | Tipo     | Note                                     |
|---------------------------|----------|------------------------------------------|
| `first_name`              | string   | Nome                                     |
| `last_name`               | string   | Cognome                                  |
| `email_address`           | string   | Identificativo unico per login           |
| `password_digest`         | string   | Per `has_secure_password`                |
| `session_token`           | string   | Gestione sessioni persistenti            |
| `prefix_tel`              | string   | Prefisso telefonico (es. 39)             |
| `tel`                     | string   | Numero di telefono                       |
| `active_brand_list_item_id` | integer | Brand attivo (multi-brand)               |
| `admin`                   | boolean  | Flag admin (default: `false`)            |
| `last_sign_in_at`         | datetime | Ultimo accesso                           |
| `sign_in_count`           | integer  | Numero accessi                           |
| `timestamps`              |          | Creazione / aggiornamento record         |

---

## 4. Flusso operativo

1. **Admin crea utente** da `/admin/users/new`.
2. **Sistema genera password temporanea** e **magic link**.
3. Admin copia il link e lo invia via WhatsApp o email.
4. **Utente clicca il link** → login diretto senza password.
5. In alternativa, l’utente può usare email + password temporanea per entrare.

---

## 5. Logout (uscita)

L’utente può uscire tramite:

### Rotta
```ruby
DELETE /session
```

### View (esempio con Tailwind)
```erb
<%= button_to "Esci", session_path,
              method: :delete,
              class: "px-4 py-2 rounded bg-gray-700 text-white" %>
```

---

## 6. Vantaggi

- Nessun sign-up pubblico → maggiore controllo.
- Accesso rapido con magic link (anche via WhatsApp).
- Password temporanea sempre disponibile come fallback.
- Possibilità di estendere in futuro con email di invito e reset password.

---

## 7. TODO futuri

- ✅ Form per cambio password utente.  
- ✅ Mailer per inviare automaticamente il magic link via email.  
- ⚡ Gestione ruoli più granulari oltre al flag `admin`.  
- ⚡ Opzionale: OTP via telefono.  
- ⚡ Pannello admin con ricerca e filtri.

---
