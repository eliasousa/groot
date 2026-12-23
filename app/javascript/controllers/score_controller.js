import { Controller } from "@hotwired/stimulus"

// Adds up the score while the questions are answered.
export default class extends Controller {
  static targets = ["question", "score", "pending"]
  static values = { pending: String, done: String }

  add() {
    const answers = this.questionTargets.map((question) => question.querySelector(":checked")).filter(Boolean)
    const pending = this.questionTargets.length - answers.length

    this.scoreTarget.textContent = answers.reduce((sum, answer) => sum + Number(answer.dataset.points), 0)
    this.pendingTarget.textContent = pending ? this.pendingValue.replace("%{count}", pending) : this.doneValue
  }
}
