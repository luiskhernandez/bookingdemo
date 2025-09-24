import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["counter"];

  connect() {
    this.clickCount = 0;
  }

  increment() {
    this.clickCount++;
    this.counterTarget.textContent = `Clicks: ${this.clickCount}`;

    // Visual feedback - add pulse animation
    this.element.classList.add("animate-pulse");
    setTimeout(() => {
      this.element.classList.remove("animate-pulse");
    }, 200);
  }
}