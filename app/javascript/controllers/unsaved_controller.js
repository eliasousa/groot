import { Controller } from "@hotwired/stimulus"

// A form edited in many places at once: the bar with its save button shows from the first change on, and leaving
// the page with changes left behind asks first.
export default class extends Controller {
  static targets = ["bar"]
  static values = { pending: Boolean, message: String }

  mark() {
    this.pendingValue = true
  }

  discard() {
    this.pendingValue = false
  }

  // The visit that follows a save is no one leaving. A refused save comes back as a new form, pending again.
  submit() {
    this.submitting = true
  }

  // Only what was changed is sent, so a page left open doesn't undo what was recorded meanwhile.
  leaveOutUnchanged({ formData }) {
    this.element.querySelectorAll("[data-saved]").forEach((field) => {
      if (field.value === field.dataset.saved) formData.delete(field.name)
    })
  }

  pendingValueChanged() {
    this.barTarget.hidden = !this.pendingValue
  }

  confirmVisit(event) {
    if (this.#leavingBehind && !confirm(this.messageValue)) event.preventDefault()
  }

  confirmUnload(event) {
    if (this.#leavingBehind) event.preventDefault()
  }

  get #leavingBehind() {
    return this.pendingValue && !this.submitting
  }
}
