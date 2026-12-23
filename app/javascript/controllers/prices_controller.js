import { Controller } from "@hotwired/stimulus"

// Keeps the prices up to date by itself: when the page opens with old ones, and from time to time while it stays
// open. The answer takes the place of this element, unless something started being edited meanwhile: what was typed
// matters more, and the new prices are already saved for the next page.
export default class extends Controller {
  static targets = ["form", "status"]
  static values = { stale: Boolean, interval: Number, updating: String }

  connect() {
    if (this.staleValue) this.update()
    this.timer = setInterval(() => this.update(), this.intervalValue)
  }

  disconnect() {
    clearInterval(this.timer)
  }

  async update() {
    if (this.#editing) return

    const status = this.statusTarget.textContent
    this.statusTarget.textContent = this.updatingValue
    const updated = await this.#fetchUpdated()
    if (updated && this.element.isConnected && !this.#editing) this.element.replaceWith(updated)
    else this.statusTarget.textContent = status
  }

  async #fetchUpdated() {
    try {
      const response = await fetch(this.formTarget.action, { method: "POST", body: new FormData(this.formTarget) })
      if (!response.ok) return null

      const page = new DOMParser().parseFromString(await response.text(), "text/html")
      return page.getElementById(this.element.id)
    } catch {
      return null
    }
  }

  get #editing() {
    return this.element.querySelector("[data-unsaved-pending-value='true']") !== null ||
      document.activeElement?.matches("input") === true
  }
}
