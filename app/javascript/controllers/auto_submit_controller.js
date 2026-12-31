import { Controller } from "@hotwired/stimulus"

// Submits the form shortly after the last change.
export default class extends Controller {
  disconnect() {
    clearTimeout(this.timeout)
  }

  submit(event) {
    // Half-converted Japanese input isn't worth searching for.
    if (event.isComposing) return

    clearTimeout(this.timeout)
    this.timeout = setTimeout(() => this.element.requestSubmit(), 250)
  }
}
