import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { url: String }
  static targets = [
    "university", "program", "method", "variant", "variantField",
    "status", "summary", "summaryTitle", "summaryDetails", "deadline", "deadlineDate", "submit"
  ]

  disconnect() {
    this.request?.abort()
  }

  universityChanged() {
    this.clear(this.programTarget)
    this.clear(this.methodTarget)
    this.clearVariant()
    this.load(
      { university_id: this.universityTarget.value },
      ({ programs }) => this.populate(this.programTarget, programs, "у этого вуза пока нет направлений.")
    )
  }

  programChanged() {
    this.clear(this.methodTarget)
    this.clearVariant()
    this.load(
      { university_id: this.universityTarget.value, program_id: this.programTarget.value },
      ({ methods }) => this.populate(this.methodTarget, methods, this.noAdmissionData)
    )
  }

  methodChanged() {
    this.clearVariant()
    this.load(
      {
        university_id: this.universityTarget.value,
        program_id: this.programTarget.value,
        admission_method_id: this.methodTarget.value
      },
      ({ options }) => {
        this.variants = options
        const choices = options.map((option, index) => ({
          id: option.id,
          name: this.variantLabel(option, index)
        }))
        this.populate(this.variantTarget, choices, this.noAdmissionData)
        this.variantFieldTarget.hidden = options.length < 2
        if (options.length === 1) this.variantTarget.value = options[0].id
        this.variantChanged()
      }
    )
  }

  variantChanged() {
    const option = this.variants.find(({ id }) => String(id) === this.variantTarget.value)
    this.summaryTarget.hidden = !option
    this.submitTarget.disabled = !option
    if (!option) return

    this.summaryTitleTarget.textContent = [option.university, option.program].join(" · ")
    this.summaryDetailsTarget.textContent = [option.method, option.year, option.conditions].filter(Boolean).join(" · ")
    this.deadlineTarget.hidden = !option.deadline
    this.deadlineDateTarget.dateTime = option.deadline || ""
    this.deadlineDateTarget.textContent = option.deadline?.split("-").reverse().join(".") || ""
  }

  get noAdmissionData() {
    return "по этому направлению пока нет данных о поступлении"
  }

  variantLabel(option, index) {
    const label = [option.year, option.conditions?.trim() || "условия не указаны"].join(" · ")
    const duplicate = this.variants.some((other, otherIndex) =>
      otherIndex !== index && other.year === option.year && (other.conditions?.trim() || "") === (option.conditions?.trim() || "")
    )
    return duplicate ? `${label} · вариант №${option.id}` : label
  }

  clearVariant() {
    this.clear(this.variantTarget)
    this.variantFieldTarget.hidden = true
    this.variants = []
    this.variantChanged()
  }

  clear(select) {
    select.options.length = 1
    select.value = ""
    select.disabled = true
  }

  populate(select, records, emptyMessage) {
    records.forEach(({ id, name }) => select.add(new Option(name, id)))
    select.disabled = records.length === 0
    this.showStatus(records.length === 0 ? emptyMessage : "")
  }

  async load(parameters, render) {
    this.request?.abort()
    this.showStatus("")
    if (Object.values(parameters).some(value => !value)) return

    const request = new AbortController()
    this.request = request
    const url = new URL(this.urlValue, window.location.href)
    url.search = new URLSearchParams(parameters)

    try {
      const response = await fetch(url, { signal: request.signal, headers: { Accept: "application/json" } })
      if (!response.ok) throw new Error("Could not load admission choices")
      const data = await response.json()
      if (!request.signal.aborted) render(data)
    } catch {
      if (!request.signal.aborted) this.showStatus("не удалось загрузить варианты. Попробуйте выбрать поле ещё раз.")
    }
  }

  showStatus(message) {
    this.statusTarget.textContent = message
    this.statusTarget.hidden = !message
  }
}
