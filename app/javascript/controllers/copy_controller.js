// app/javascript/controllers/copy_controller.js
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { text: String }

  async run(event) {
    event.preventDefault()
    const fromController = this.textValue
    const fromButton = event.currentTarget.dataset.copyTextValue
    const text = fromController || fromButton

    if (!text) return this.flash(event.currentTarget, "Nessun testo")

    if (window.isSecureContext && navigator.clipboard?.writeText) {
      try { await navigator.clipboard.writeText(text); return this.flash(event.currentTarget, "Copiato!") } catch {}
    }
    try {
      const ta = document.createElement("textarea")
      ta.value = text; ta.readOnly = true; ta.style.position = "fixed"; ta.style.top = "-1000px"
      document.body.appendChild(ta); ta.select()
      const ok = document.execCommand("copy")
      document.body.removeChild(ta)
      this.flash(event.currentTarget, ok ? "Copiato!" : "Errore copia")
    } catch { this.flash(event.currentTarget, "Errore copia") }
  }

  flash(el, msg) {
    const old = el.textContent
    el.textContent = msg
    setTimeout(() => (el.textContent = old), 1200)
  }
}

