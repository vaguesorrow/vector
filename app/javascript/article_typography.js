// Mirrored in the Rails site and Mini App.
const blockElements = new Set([
  "ADDRESS", "ARTICLE", "ASIDE", "BLOCKQUOTE", "BR", "DD", "DIV", "DL", "DT",
  "FIGCAPTION", "FIGURE", "H1", "H2", "H3", "H4", "H5", "H6", "HR", "LI",
  "OL", "P", "SECTION", "TABLE", "TBODY", "TD", "TH", "THEAD", "TR", "UL"
])
const literalElements = new Set(["CODE", "KBD", "PRE", "SAMP", "SCRIPT", "STYLE", "TEMPLATE", "TEXTAREA"])

function needsNonbreakingSpace(before, after) {
  if (!before.trim() || !after.trim()) return false

  if (/^[:.,!?;»”’…)\]}]/u.test(after) || /[«„“‘([{]$/u.test(before)) return true
  if (/^[—–][\s\u00a0]/u.test(after)) return true
  if (/(?:^|[^\p{L}\p{N}])(?:в|во|к|ко|с|со|у|о|об|от|до|по|за|из|на|над|под|при|без|для)$/iu.test(before)) return true
  if (/\d$/u.test(before) && /^(?:px|кг|мг|г|км|м|см|мм|л|мл|м²|м³|%)(?![\p{L}\p{N}])/iu.test(after)) return true

  return /(?:^|[^\p{L}\p{N}])\p{Lu}\.$/u.test(before) && /^\p{Lu}/u.test(after)
}

export function applyArticleTypography(root) {
  let nodes = []

  // Join inline text for the analysis, then write back into the original nodes.
  // This keeps a short phrase together even when part of it is emphasized or linked.
  function applyTextRun() {
    if (!nodes.length) return
    const source = nodes.map(node => node.data).join("")
      // Quill used to serialize every ordinary space as a nonbreaking space.
      .replace(/(?<!\S)(?:\S+\u00a0){3,}\S+/gu, run => run.replaceAll("\u00a0", " "))
    const characters = source.split("")
    for (const space of source.matchAll(/[ \t\r\n\f]+/g)) {
      const start = space.index
      const end = start + space[0].length
      if (needsNonbreakingSpace(source.slice(Math.max(0, start - 32), start), source.slice(end, end + 32))) {
        characters[start] = "\u00a0"
        characters.fill("", start + 1, end)
      }
    }

    let offset = 0
    for (const node of nodes) {
      const end = offset + node.length
      const updated = characters.slice(offset, end).join("")
      if (node.data !== updated) node.data = updated
      offset = end
    }
    nodes = []
  }

  function visit(node) {
    if (node.nodeType === Node.TEXT_NODE) {
      nodes.push(node)
      return
    }
    if (node.nodeType !== Node.ELEMENT_NODE) return
    if (literalElements.has(node.tagName)) {
      applyTextRun()
      return
    }

    const boundary = blockElements.has(node.tagName)
    if (boundary) applyTextRun()
    for (const child of node.childNodes) visit(child)
    if (boundary) applyTextRun()
  }

  for (const child of root.childNodes) visit(child)
  applyTextRun()

  for (const link of root.querySelectorAll("a")) {
    const label = link.textContent.trim()
    const visibleAddress = /^(?:https?:\/\/|www\.|[\p{L}\p{N}.-]+\.[\p{L}]{2,}\/)/iu.test(label)
    link.toggleAttribute("data-long-url", link.hasAttribute("href") && label.length >= 32 &&
      visibleAddress && !/\s/u.test(label))
  }
}
