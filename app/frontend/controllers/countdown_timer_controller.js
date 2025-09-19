import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="countdown-timer"
export default class extends Controller {
  static targets = ["display"]
  static values = {
    expiresAt: String,
    redirectPath: String
  }

  connect() {
    this.startCountdown()
  }

  disconnect() {
    this.stopCountdown()
  }

  startCountdown() {
    this.updateTimer()
    this.timer = setInterval(() => {
      this.updateTimer()
    }, 1000)
  }

  stopCountdown() {
    if (this.timer) {
      clearInterval(this.timer)
      this.timer = null
    }
  }

  updateTimer() {
    const expiresAt = new Date(this.expiresAtValue)
    const now = new Date()
    const timeLeft = expiresAt - now

    if (timeLeft <= 0) {
      this.displayExpired()
      this.stopCountdown()
      if (this.redirectPathValue) {
        setTimeout(() => {
          window.location.href = this.redirectPathValue
        }, 2000)
      }
      return
    }

    const minutes = Math.floor(timeLeft / 60000)
    const seconds = Math.floor((timeLeft % 60000) / 1000)

    const display = `${minutes}:${seconds.toString().padStart(2, '0')}`

    if (this.hasDisplayTarget) {
      this.displayTarget.textContent = display

      // Add visual urgency as time runs out
      if (timeLeft < 60000) { // Less than 1 minute
        this.displayTarget.classList.add('text-red-600', 'font-bold')
        this.displayTarget.classList.remove('text-yellow-700')
      } else if (timeLeft < 180000) { // Less than 3 minutes
        this.displayTarget.classList.add('text-orange-600', 'font-semibold')
        this.displayTarget.classList.remove('text-yellow-700')
      }
    }
  }

  displayExpired() {
    if (this.hasDisplayTarget) {
      this.displayTarget.textContent = "EXPIRED"
      this.displayTarget.classList.add('text-red-600', 'font-bold', 'uppercase')
      this.displayTarget.classList.remove('text-yellow-700', 'text-orange-600')
    }

    // Show expired message to user
    this.showExpiredNotification()
  }

  showExpiredNotification() {
    // Create and show a notification that the hold has expired
    const notification = document.createElement('div')
    notification.className = 'fixed top-4 right-4 z-50 max-w-sm w-full bg-red-50 border border-red-200 rounded-md p-4 shadow-lg'
    notification.innerHTML = `
      <div class="flex">
        <div class="flex-shrink-0">
          <svg class="h-5 w-5 text-red-400" viewBox="0 0 20 20" fill="currentColor">
            <path fill-rule="evenodd" d="M10 18a8 8 0 100-16 8 8 0 000 16zM8.707 7.293a1 1 0 00-1.414 1.414L8.586 10l-1.293 1.293a1 1 0 101.414 1.414L10 11.414l1.293 1.293a1 1 0 001.414-1.414L11.414 10l1.293-1.293a1 1 0 00-1.414-1.414L10 8.586 8.707 7.293z" clip-rule="evenodd" />
          </svg>
        </div>
        <div class="ml-3">
          <h3 class="text-sm font-medium text-red-800">Hold Expired</h3>
          <div class="mt-2 text-sm text-red-700">
            <p>Your booking hold has expired. The time slot is now available for others to book.</p>
          </div>
        </div>
      </div>
    `

    document.body.appendChild(notification)

    // Remove notification after 5 seconds
    setTimeout(() => {
      if (notification.parentNode) {
        notification.parentNode.removeChild(notification)
      }
    }, 5000)
  }
}