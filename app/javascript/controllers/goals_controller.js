import { Controller } from "@hotwired/stimulus"

// Adds up the goals while they are typed, saying how far from 100% they are.
export default class extends Controller {
  static targets = ["goal", "total"]
  static values = { done: String, missing: String, extra: String }

  add() {
    const total = this.goalTargets.reduce((sum, goal) => sum + (parseInt(goal.value, 10) || 0), 0)
    const text = total === 100 ? this.doneValue : total < 100 ? this.missingValue : this.extraValue
    this.totalTarget.textContent = text.replace("%{total}", total).replace("%{points}", Math.abs(100 - total))
  }
}
