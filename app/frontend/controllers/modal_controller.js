import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="modal"
export default class extends Controller {
  static targets = ["backdrop", "dialog"]
  static classes = ["open", "closed"]

  connect() {
    this.close()
  }

  open() {
    this.element.classList.remove("hidden")
    document.body.style.overflow = "hidden"

    // Animate in
    requestAnimationFrame(() => {
      if (this.hasBackdropTarget) {
        this.backdropTarget.classList.add("opacity-100")
        this.backdropTarget.classList.remove("opacity-0")
      }

      if (this.hasDialogTarget) {
        this.dialogTarget.classList.add("opacity-100", "translate-y-0", "sm:scale-100")
        this.dialogTarget.classList.remove("opacity-0", "translate-y-4", "sm:translate-y-0", "sm:scale-95")
      }
    })

    // Set focus to first focusable element
    this.setInitialFocus()

    // Listen for escape key
    this.escapeListener = this.handleEscape.bind(this)
    document.addEventListener("keydown", this.escapeListener)
  }

  close() {
    // Animate out
    if (this.hasBackdropTarget) {
      this.backdropTarget.classList.add("opacity-0")
      this.backdropTarget.classList.remove("opacity-100")
    }

    if (this.hasDialogTarget) {
      this.dialogTarget.classList.add("opacity-0", "translate-y-4", "sm:translate-y-0", "sm:scale-95")
      this.dialogTarget.classList.remove("opacity-100", "translate-y-0", "sm:scale-100")
    }

    // Hide after animation
    setTimeout(() => {
      this.element.classList.add("hidden")
      document.body.style.overflow = ""
    }, 200)

    // Remove escape listener
    if (this.escapeListener) {
      document.removeEventListener("keydown", this.escapeListener)
      this.escapeListener = null
    }
  }

  toggle() {
    if (this.element.classList.contains("hidden")) {
      this.open()
    } else {
      this.close()
    }
  }

  backdropClick(event) {
    if (event.target === event.currentTarget) {
      this.close()
    }
  }

  handleEscape(event) {
    if (event.key === "Escape") {
      this.close()
    }
  }

  setInitialFocus() {
    const focusableElements = this.element.querySelectorAll(
      'button, [href], input, select, textarea, [tabindex]:not([tabindex="-1"])'
    )

    if (focusableElements.length > 0) {
      focusableElements[0].focus()
    }
  }

  // Action methods that can be called via data-action
  show() {
    this.open()
  }

  hide() {
    this.close()
  }
}