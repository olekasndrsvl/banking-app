import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["button", "menu"]

  connect() {
    this.element.dataset.navbarConnected = "true"
    this.close()
  }

  toggle() {
    this.expandedValue ? this.close() : this.open()
  }

  open() {
    this.buttonTarget.setAttribute("aria-expanded", "true")
    this.menuTarget.classList.add("show")
  }

  close() {
    this.buttonTarget.setAttribute("aria-expanded", "false")
    this.menuTarget.classList.remove("show")
  }

  get expandedValue() {
    return this.buttonTarget.getAttribute("aria-expanded") === "true"
  }
}
