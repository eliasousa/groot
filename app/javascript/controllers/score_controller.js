import { Controller } from "@hotwired/stimulus"

// Adds up the score while the questions are answered, and puts them away while there is a typed one in their place.
export default class extends Controller {
  static targets = ["typed", "answers", "question", "score", "pending"]

  toggle() {
    if (this.hasAnswersTarget) this.answersTarget.hidden = this.typedTarget.value.trim() !== ""
  }

  add() {
    const answers = this.questionTargets.map((question) => question.querySelector(":checked")).filter(Boolean)
    const pending = this.questionTargets.length - answers.length
    const { pending: pendingText, done } = this.answersTarget.dataset

    this.scoreTarget.textContent = answers.reduce((sum, answer) => sum + Number(answer.dataset.points), 0)
    this.pendingTarget.textContent = pending ? pendingText.replace("%{count}", pending) : done
  }
}
