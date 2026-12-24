import { Controller } from "@hotwired/stimulus"

// Counts the boxes that are checked. The page changes under them as entries are confirmed, and comes from the server with
// the boxes as they start, so the ones that were touched are put back as they were left.
export default class extends Controller {
  static targets = ["box", "total", "submit", "bar"]

  initialize() {
    this.touched = new Map()
  }

  connect() {
    this.#update()
  }

  count({ target }) {
    if (!this.boxTargets.includes(target)) return

    this.touched.set(target.dataset.key, target.checked)
    this.#update()
  }

  restore() {
    this.boxTargets.forEach((box) => {
      box.checked = this.touched.get(box.dataset.key) ?? box.defaultChecked
    })
    this.#update()
  }

  #update() {
    const total = this.boxTargets.filter((box) => box.checked).length
    this.totalTarget.textContent = total
    if (this.hasSubmitTarget) this.submitTarget.disabled = total === 0
    if (this.hasBarTarget) this.barTarget.hidden = total === 0
  }
}
