import { Turbo } from "@hotwired/turbo-rails"
import { spinner } from "spinner"

// While a form is sent, the button that sent it keeps its colors and spins an icon in place of its own. Turbo
// marks it aria-disabled and ignores clicks on it meanwhile, and swaps its label for data-turbo-submits-with. When
// the answer leaves the page as it was, the button comes back as it was.
Turbo.config.forms.submitter = "aria-disabled"

// Turbo's bar shows sooner than its default half a second, so a slow page is noticed.
Turbo.config.drive.progressBarDelay = 200

const button = (event) => {
  const submitter = event.detail.formSubmission.submitter
  return submitter instanceof HTMLButtonElement ? submitter : null
}

addEventListener("turbo:submit-start", (event) => {
  const submitter = button(event)
  if (!submitter) return

  submitter.setAttribute("aria-busy", "true")
  submitter.querySelectorAll("svg").forEach((icon) => icon.setAttribute("data-submitting-hidden", ""))
  submitter.insertAdjacentHTML("afterbegin", spinner("submitting"))
})

addEventListener("turbo:submit-end", (event) => {
  const submitter = button(event)
  if (!submitter) return

  submitter.removeAttribute("aria-busy")
  submitter.querySelectorAll("[data-submitting]").forEach((spinner) => spinner.remove())
  submitter.querySelectorAll("[data-submitting-hidden]").forEach((icon) => icon.removeAttribute("data-submitting-hidden"))
})
