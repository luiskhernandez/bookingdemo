import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="calendar"
export default class extends Controller {
  static targets = ["slot", "navigation"]
  static values = {
    tutorId: String,
    refreshInterval: { type: Number, default: 30000 }, // 30 seconds
    autoRefresh: { type: Boolean, default: true }
  }

  connect() {
    this.bindSlotEvents()
    if (this.autoRefreshValue) {
      this.startAutoRefresh()
    }
  }

  disconnect() {
    this.stopAutoRefresh()
  }

  bindSlotEvents() {
    this.slotTargets.forEach(slot => {
      if (!slot.disabled) {
        slot.addEventListener('click', this.handleSlotClick.bind(this))
      }
    })
  }

  handleSlotClick(event) {
    event.preventDefault()
    const button = event.currentTarget

    // Show loading state
    const originalText = button.textContent
    button.textContent = 'Booking...'
    button.disabled = true
    button.classList.add('opacity-50', 'cursor-not-allowed')

    // Submit the form
    const form = button.closest('form')
    if (form) {
      form.submit()
    }

    // Reset button state after a timeout (in case submission fails)
    setTimeout(() => {
      button.textContent = originalText
      button.disabled = false
      button.classList.remove('opacity-50', 'cursor-not-allowed')
    }, 5000)
  }

  navigateWeek(event) {
    event.preventDefault()
    const link = event.currentTarget
    const url = link.href

    // Show loading state for navigation
    if (this.hasNavigationTarget) {
      this.navigationTarget.style.opacity = '0.5'
    }

    // Navigate to new week
    window.location.href = url
  }

  refreshCalendar() {
    // Refresh the current page to get updated availability
    const url = new URL(window.location)

    fetch(url, {
      headers: {
        'Accept': 'text/html',
        'X-Requested-With': 'XMLHttpRequest'
      }
    })
    .then(response => response.text())
    .then(html => {
      // Parse the response and update the calendar
      const parser = new DOMParser()
      const doc = parser.parseFromString(html, 'text/html')

      // Find the calendar container in the response
      const newCalendar = doc.querySelector('[data-controller="calendar"]')
      if (newCalendar) {
        // Replace the current calendar with the updated one
        this.element.innerHTML = newCalendar.innerHTML
        this.bindSlotEvents()
      }
    })
    .catch(error => {
      console.warn('Failed to refresh calendar:', error)
    })
  }

  startAutoRefresh() {
    this.refreshTimer = setInterval(() => {
      this.refreshCalendar()
    }, this.refreshIntervalValue)
  }

  stopAutoRefresh() {
    if (this.refreshTimer) {
      clearInterval(this.refreshTimer)
      this.refreshTimer = null
    }
  }

  // Manual refresh triggered by user
  manualRefresh() {
    this.showRefreshIndicator()
    this.refreshCalendar()
  }

  showRefreshIndicator() {
    // Create a subtle refresh indicator
    const indicator = document.createElement('div')
    indicator.className = 'fixed top-4 right-4 z-50 bg-blue-100 border border-blue-200 rounded-md p-2 text-sm text-blue-800'
    indicator.textContent = 'Refreshing calendar...'

    document.body.appendChild(indicator)

    setTimeout(() => {
      if (indicator.parentNode) {
        indicator.parentNode.removeChild(indicator)
      }
    }, 2000)
  }
}