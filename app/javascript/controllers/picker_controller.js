import { Controller } from "@hotwired/stimulus"

// Looks up creators by any of their names and fills in the ids of the one picked.
// The name target is optional, for when only the creator matters.
export default class extends Controller {
  static targets = [ "query", "creator", "name", "results" ]
  static values = { url: String }

  disconnect() {
    clearTimeout(this.timeout)
  }

  search(event) {
    this.#fill("", "")
    if (event.isComposing) return

    clearTimeout(this.timeout)
    this.timeout = setTimeout(() => this.#load(), 200)
  }

  pick({ params: { creator, name, label } }) {
    this.#fill(creator, name)
    this.queryTarget.value = label
    this.queryTarget.focus()
    this.#close()
  }

  navigate(event) {
    if (event.isComposing || this.resultsTarget.hidden) return

    if (event.key === "Escape") {
      this.queryTarget.focus()
      this.#close()
    } else if (event.key === "ArrowDown" || event.key === "ArrowUp") {
      event.preventDefault()
      const stops = [ this.queryTarget, ...this.resultsTarget.querySelectorAll("button") ]
      const step = event.key === "ArrowDown" ? 1 : -1
      stops.at((stops.indexOf(document.activeElement) + step) % stops.length).focus()
    } else if (event.key === "Enter" && event.target === this.queryTarget) {
      event.preventDefault()
      this.resultsTarget.querySelector("button")?.click()
    }
  }

  // Safari doesn't focus clicked buttons, which would look like leaving the field.
  keepFocus(event) {
    event.preventDefault()
  }

  leave({ relatedTarget }) {
    if (!this.element.contains(relatedTarget)) this.#close()
  }

  async #load() {
    const query = this.queryTarget.value
    if (!query.trim()) return this.#close()

    const response = await fetch(`${this.urlValue}?${new URLSearchParams({ q: query })}`)
    const html = await response.text()

    // Ignore answers to an earlier question.
    if (response.ok && query === this.queryTarget.value && this.element.contains(document.activeElement)) {
      this.resultsTarget.innerHTML = html
      this.resultsTarget.hidden = false
    }
  }

  #fill(creator, name) {
    this.creatorTarget.value = creator
    if (this.hasNameTarget) this.nameTarget.value = name
  }

  #close() {
    clearTimeout(this.timeout)
    this.resultsTarget.hidden = true
  }
}
