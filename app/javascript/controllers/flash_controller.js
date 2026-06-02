import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
    static values = { delay: Number }

    connect() {
        this.timeout = setTimeout(() => {
            this.element.remove()
        }, this.delayValue || 3500)
    }

    disconnect() {
        clearTimeout(this.timeout)
    }

    close() {
        this.element.remove()
    }
}
