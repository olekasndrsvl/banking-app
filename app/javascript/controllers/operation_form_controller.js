import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = [
    "operationType",
    "recipientType",
    "recipientWrapper",
    "selfTransferSection",
    "otherTransferSection",
    "targetType",
    "accountNumberSection",
    "phoneNumberSection",
  ]

  connect() {
    this.sync()
  }

  sync() {
    const isTransfer = this.operationTypeTarget.value === "transfer"
    const isSelfTransfer = this.hasRecipientTypeTarget && this.recipientTypeTarget.value === "self"
    const isAccountNumberTarget = !this.hasTargetTypeTarget || this.targetTypeTarget.value === "account_number"

    this.toggle(this.recipientWrapperTarget, !isTransfer)
    this.toggle(this.selfTransferSectionTarget, !isTransfer || !isSelfTransfer)
    this.toggle(this.otherTransferSectionTarget, !isTransfer || isSelfTransfer)

    if (this.hasAccountNumberSectionTarget) {
      this.toggle(this.accountNumberSectionTarget, !isTransfer || isSelfTransfer || !isAccountNumberTarget)
    }

    if (this.hasPhoneNumberSectionTarget) {
      this.toggle(this.phoneNumberSectionTarget, !isTransfer || isSelfTransfer || isAccountNumberTarget)
    }
  }

  toggle(element, hidden) {
    element.classList.toggle("d-none", hidden)

    element.querySelectorAll("input, select, textarea").forEach((field) => {
      field.disabled = hidden
    })
  }
}
