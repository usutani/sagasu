import { Controller } from "@hotwired/stimulus"

// Adds and removes rows of nested attributes.
export default class extends Controller {
  static targets = [ "list", "template", "row" ]

  add() {
    this.listTarget.insertAdjacentHTML("beforeend", this.templateTarget.innerHTML.replaceAll("NEW_ROW", Date.now()))
    this.rowTargets.at(-1).querySelector("input:not([type=hidden]), select").focus()
  }

  // The row stays in the form, so that the server hears about the removal.
  remove(event) {
    const row = this.rowTargets.find(row => row.contains(event.target))
    row.querySelector("[data-nested-rows-destroy]").value = "1"
    row.hidden = true
  }
}
