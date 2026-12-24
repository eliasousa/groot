import { Controller } from "@hotwired/stimulus"

// On a narrow screen the menu scrolls sideways. This brings the page that is open into view.
export default class extends Controller {
  static targets = ["current"]

  currentTargetConnected(link) {
    link.scrollIntoView({ inline: "center", block: "nearest" })
  }
}
