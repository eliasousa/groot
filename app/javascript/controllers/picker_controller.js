import { Controller } from "@hotwired/stimulus"

// The list of categories, in a sheet over the page. It is opened for one entry, by its button, or for the ones that are
// selected, and the category chosen in it is sent for them.
export default class extends Controller {
  static targets = ["dialog", "keys", "subject", "kind"]

  open({ params }) {
    this.#show([params.key], params.subject, [params.inflow])
  }

  openSelected() {
    const boxes = [...this.element.querySelectorAll("#others input[type=checkbox]:checked")]
    const subject = boxes.map((box) => box.closest("li").querySelector("p").textContent.trim()).join(", ")
    this.#show(boxes.map((box) => box.dataset.key), subject, boxes.map((box) => box.dataset.inflow === "true"))
  }

  close() {
    this.dialogTarget.close()
  }

  // The dialog itself is only clicked on what is behind it.
  closeOutside(event) {
    if (event.target === this.dialogTarget) this.close()
  }

  #show(keys, subject, inflows) {
    this.keysTarget.replaceChildren(...keys.map((key) => {
      const input = document.createElement("input")
      Object.assign(input, { type: "hidden", name: "keys[]", value: key })
      return input
    }))
    this.subjectTarget.textContent = subject

    // Nothing that went out is income. What came in usually is, and may also be the refund of an expense.
    const onlyOut = !inflows.includes(true)
    const onlyIn = !inflows.includes(false)
    this.kindTargets.forEach((kind) => {
      kind.hidden = kind.dataset.kind === "income" && onlyOut
      kind.style.order = kind.dataset.kind === "income" && onlyIn ? -1 : 0
    })
    this.dialogTarget.showModal()
    this.dialogTarget.scrollTop = 0
  }
}
