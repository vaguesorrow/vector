import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["pupil"]

  connect() {
    this.motion = window.matchMedia("(prefers-reduced-motion: reduce)")
    this.handlers = new AbortController()
    const { signal } = this.handlers
    window.addEventListener("pointermove", this.track, { signal, passive: true })
    window.addEventListener("pointerout", this.leave, { signal })
    window.addEventListener("blur", this.reset, { signal })
    window.addEventListener("resize", this.reset, { signal })
    this.motion.addEventListener("change", this.reset, { signal })
    document.addEventListener("turbo:before-cache", this.reset, { signal })
  }

  disconnect() {
    this.handlers.abort()
    this.reset()
  }

  track = (event) => {
    if (event.pointerType === "touch" || this.motion.matches) {
      this.reset()
      return
    }

    this.pointer = { x: event.clientX, y: event.clientY }
    if (this.frame == null) this.frame = requestAnimationFrame(this.look)
  }

  look = () => {
    this.frame = null
    for (const pupil of this.pupilTargets) {
      const { left, top, width, height } = pupil.parentElement.getBoundingClientRect()
      const centerX = left + Number.parseFloat(getComputedStyle(pupil).left)
      const centerY = top + height * 226.23 / 540
      const dx = this.pointer.x - centerX
      const dy = this.pointer.y - centerY
      const distance = Math.max(80, Math.hypot(dx, dy))

      // These travel radii keep the exported pupil inside the white ellipse.
      pupil.style.transform = `translate(${dx / distance * width * 14 / 565}px, ${dy / distance * height * 22 / 540}px)`
    }
  }

  leave = (event) => {
    if (!event.relatedTarget) this.reset()
  }

  reset = () => {
    if (this.frame != null) cancelAnimationFrame(this.frame)
    this.frame = null
    for (const pupil of this.pupilTargets) pupil.style.removeProperty("transform")
  }
}
