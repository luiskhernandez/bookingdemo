import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="auto-refresh"
export default class extends Controller {
  static values = {
    interval: { type: Number, default: 30000 }, // 30 seconds
    url: String,
    enabled: { type: Boolean, default: true }
  }

  connect() {
    if (this.enabledValue) {
      this.startRefresh()
    }
  }

  disconnect() {
    this.stopRefresh()
  }

  startRefresh() {
    this.timer = setInterval(() => {
      this.refresh()
    }, this.intervalValue)
  }

  stopRefresh() {
    if (this.timer) {
      clearInterval(this.timer)
      this.timer = null
    }
  }

  async refresh() {
    try {
      const url = this.urlValue || window.location.href
      const response = await fetch(url, {
        headers: {
          'Accept': 'text/html',
          'X-Requested-With': 'XMLHttpRequest',
          'Cache-Control': 'no-cache'
        }
      })

      if (response.ok) {
        const html = await response.text()
        this.updateContent(html)
        this.dispatch('refreshed', { detail: { success: true } })
      } else {
        console.warn('Auto-refresh failed:', response.status, response.statusText)
        this.dispatch('refreshed', { detail: { success: false, error: response.statusText } })
      }
    } catch (error) {
      console.warn('Auto-refresh error:', error)
      this.dispatch('refreshed', { detail: { success: false, error: error.message } })
    }
  }

  updateContent(html) {
    // Parse the new content
    const parser = new DOMParser()
    const doc = parser.parseFromString(html, 'text/html')

    // Find elements to update based on data-auto-refresh-target
    const targets = this.element.querySelectorAll('[data-auto-refresh-target]')

    targets.forEach(target => {
      const targetName = target.dataset.autoRefreshTarget
      const newElement = doc.querySelector(`[data-auto-refresh-target="${targetName}"]`)

      if (newElement) {
        // Preserve any active states or user interactions
        this.preserveState(target, newElement)

        // Update the content
        target.innerHTML = newElement.innerHTML

        // Re-initialize any Stimulus controllers in the updated content
        this.application.start()
      }
    })
  }

  preserveState(oldElement, newElement) {
    // Preserve form input values
    const oldInputs = oldElement.querySelectorAll('input, select, textarea')
    const newInputs = newElement.querySelectorAll('input, select, textarea')

    oldInputs.forEach((oldInput, index) => {
      const newInput = newInputs[index]
      if (newInput && oldInput.value !== oldInput.defaultValue) {
        newInput.value = oldInput.value
      }
    })

    // Preserve expanded/collapsed states
    const oldExpandable = oldElement.querySelectorAll('[aria-expanded]')
    const newExpandable = newElement.querySelectorAll('[aria-expanded]')

    oldExpandable.forEach((oldEl, index) => {
      const newEl = newExpandable[index]
      if (newEl) {
        newEl.setAttribute('aria-expanded', oldEl.getAttribute('aria-expanded'))
      }
    })
  }

  // Manual refresh trigger
  manualRefresh() {
    this.showRefreshIndicator()
    this.refresh()
  }

  showRefreshIndicator() {
    // Create a subtle refresh indicator
    const indicator = document.createElement('div')
    indicator.className = 'fixed top-4 left-1/2 transform -translate-x-1/2 z-50 bg-blue-100 border border-blue-200 rounded-md px-3 py-2 text-sm text-blue-800 shadow-lg'
    indicator.innerHTML = `
      <div class="flex items-center space-x-2">
        <svg class="animate-spin h-4 w-4 text-blue-600" fill="none" viewBox="0 0 24 24">
          <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4"></circle>
          <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4zm2 5.291A7.962 7.962 0 014 12H0c0 3.042 1.135 5.824 3 7.938l3-2.647z"></path>
        </svg>
        <span>Refreshing...</span>
      </div>
    `

    document.body.appendChild(indicator)

    // Remove indicator after animation
    setTimeout(() => {
      indicator.style.opacity = '0'
      setTimeout(() => {
        if (indicator.parentNode) {
          indicator.parentNode.removeChild(indicator)
        }
      }, 200)
    }, 1500)
  }

  // Toggle auto-refresh
  toggle() {
    if (this.timer) {
      this.stopRefresh()
      this.enabledValue = false
    } else {
      this.startRefresh()
      this.enabledValue = true
    }

    this.dispatch('toggled', { detail: { enabled: this.enabledValue } })
  }

  // Pause/resume methods
  pause() {
    this.stopRefresh()
    this.dispatch('paused')
  }

  resume() {
    if (this.enabledValue) {
      this.startRefresh()
      this.dispatch('resumed')
    }
  }
}