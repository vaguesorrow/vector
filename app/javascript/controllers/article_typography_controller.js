import { Controller } from "@hotwired/stimulus"
import { applyArticleTypography } from "article_typography"

export default class extends Controller {
  static targets = ["source", "content", "outline"]

  async connect() {
    if (this.hasSourceTarget) {
      const [{ marked }, { default: DOMPurify }] = await Promise.all([import("marked"), import("dompurify")])
      if (!this.element.isConnected) return

      const html = marked.parse(this.sourceTarget.value, { async: false })
      this.contentTarget.replaceChildren(DOMPurify.sanitize(html, {
        RETURN_DOM_FRAGMENT: true,
        USE_PROFILES: { html: true },
        FORBID_TAGS: ["form", "button", "input", "select", "textarea", "style"],
        FORBID_ATTR: ["style", "contenteditable", "srcset"]
      }))
    }

    applyArticleTypography(this.textRoot)
    if (this.hasOutlineTarget) this.buildOutline()
    this.desktop = window.matchMedia("(min-width: 1024px)")
    this.originalText = new Map()
    this.updateHyphenation = () => this.hyphenate()
    this.beforeCache = () => this.restoreText()
    this.desktop.addEventListener("change", this.updateHyphenation)
    document.addEventListener("turbo:before-cache", this.beforeCache)
    this.hyphenate()
  }

  get textRoot() {
    return this.hasContentTarget ? this.contentTarget : this.element
  }

  buildOutline() {
    const list = document.createElement("ol")
    const headings = this.textRoot.querySelectorAll("h1, h2, h3, h4, h5, h6")
    headings.forEach((heading, index) => {
      const label = heading.textContent.trim()
      if (!label) return

      if (!heading.id) {
        let id = `article-section-${index + 1}`
        while (document.getElementById(id)) id += "-section"
        heading.id = id
      }
      const item = document.createElement("li")
      const link = document.createElement("a")
      link.href = `#${encodeURIComponent(heading.id)}`
      link.textContent = label
      item.append(link)
      list.append(item)
    })
    this.outlineTarget.replaceChildren(list)
    this.outlineTarget.hidden = list.children.length === 0
  }

  disconnect() {
    this.desktop?.removeEventListener("change", this.updateHyphenation)
    document.removeEventListener("turbo:before-cache", this.beforeCache)
    this.restoreText()
    this.desktop = null
  }

  async hyphenate() {
    if (!this.desktop?.matches) {
      this.restoreText()
      return
    }

    const { hyphenateRussian } = await import("hyphen-ru")
    if (!this.desktop?.matches || this.originalText.size) return

    const walker = document.createTreeWalker(this.textRoot, NodeFilter.SHOW_TEXT)
    while (walker.nextNode()) {
      const node = walker.currentNode
      if (node.parentElement.closest("a, pre, code, kbd, samp, textarea, [lang]:not([lang|='ru'])")) continue

      const text = node.data
      const hyphenated = text.replace(
        /(?<![\p{L}\p{N}\u00ad])[А-ЯЁа-яё]{7,}(?![\p{L}\p{N}\u00ad])/gu,
        word => hyphenateRussian(word)
      )
      if (hyphenated !== text) {
        this.originalText.set(node, text)
        node.data = hyphenated
      }
    }
  }

  restoreText() {
    for (const [node, text] of this.originalText || []) node.data = text
    this.originalText?.clear()
  }
}
