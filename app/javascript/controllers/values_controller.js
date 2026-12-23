import { Controller } from "@hotwired/stimulus"

const ONE_YEAR = 60 * 60 * 24 * 365

// Hides the amounts on this device and leaves the percentages. The cookie lets the server draw the next page that way.
export default class extends Controller {
  toggle() {
    const hidden = document.documentElement.toggleAttribute("data-values-hidden")
    document.cookie = `groot_values=${hidden ? "hidden" : "shown"}; path=/; max-age=${ONE_YEAR}; samesite=lax`
  }
}
