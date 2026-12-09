import { Controller } from "@hotwired/stimulus"
import Quill, { articleFormats, marked } from "article_editor"

export default class extends Controller {
  static targets = ["source", "content"]
  static values = { format: String }

  connect() {
    this.contentTarget.replaceChildren()
    this.quill = new Quill(this.contentTarget, {
      readOnly: true,
      modules: { toolbar: false },
      formats: articleFormats
    })
    const html = this.formatValue === "html" ? this.sourceTarget.value : marked.parse(this.sourceTarget.value, { async: false })
    this.quill.setContents(this.quill.clipboard.convert({ html }), "silent")
    this.quill.root.removeAttribute("contenteditable")
    this.quill.root.setAttribute("aria-label", "текст статьи")
  }
}
