import { Controller } from "@hotwired/stimulus"

// Adds up the goals while they are typed or slid, saying how far from 100% they are.
export default class extends Controller {
  static targets = ["goal", "slider", "total"]
  static values = { done: String, missing: String, extra: String }

  slide({ target }) {
    const goal = this.goalTargets.find((field) => field.dataset.goal === target.dataset.goal)
    if (goal) goal.value = target.value
    this.add()
  }

  sync({ target }) {
    const slider = this.sliderTargets.find((range) => range.dataset.goal === target.dataset.goal)
    if (slider) slider.value = Math.min(100, Math.max(0, parseInt(target.value, 10) || 0))
  }

  add() {
    const total = this.goalTargets.reduce((sum, goal) => sum + (parseInt(goal.value, 10) || 0), 0)
    const text = total === 100 ? this.doneValue : total < 100 ? this.missingValue : this.extraValue
    this.totalTarget.textContent = text.replace("%{total}", total).replace("%{points}", Math.abs(100 - total))
  }
}
