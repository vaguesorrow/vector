import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["university", "program"]

  connect() {
    this.nextIndex = Date.now()
    this.filterPrograms()
  }

  filterPrograms() {
    for (const option of this.programTarget.options) {
      if (!option.value) continue

      const available = option.dataset.universityId === this.universityTarget.value
      if (!available && option.selected) this.programTarget.value = ""
      option.hidden = !available
      option.disabled = !available
    }
  }

  add(event) {
    const group = event.target.closest("[data-nested-group]")
    const list = group.querySelector(":scope > [data-nested-list]")
    const template = group.querySelector(":scope > [data-nested-template]")
    const positions = [...list.children].filter(row => !row.hidden)
      .map(row => Number(row.querySelector("[data-nested-position]").value))

    const row = document.createElement("template")
    row.innerHTML = template.innerHTML.replaceAll(template.dataset.placeholder, String(this.nextIndex++))
    row.content.querySelector("[data-nested-position]").value = Math.max(-1, ...positions) + 1
    list.appendChild(row.content)
  }

  remove(event) {
    const row = event.target.closest("[data-nested-row]")
    row.querySelector("[data-nested-destroy]").value = "1"
    row.hidden = true
  }
}
