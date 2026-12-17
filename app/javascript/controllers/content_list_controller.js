import { Controller } from "@hotwired/stimulus"
import Thumbnail from "src/modules/thumbnail"
import contentListItems from "src/modules/content_list_items"

export default class extends Controller {
  static targets = ["listItem"]
  static values = { selectedFileUrl: String, formats: Array }

  connect() {
    // The viewer can open on an item far down a long list; we need to wait
    // until it's onscreen and then scroll down to whatever item is active
    this.revealObserver = new ResizeObserver(() => this.revealActiveItem())
    this.revealObserver.observe(this.element)
  }

  disconnect() {
    this.revealObserver.disconnect()
  }

  // Scroll the list so that the active item is visible, once
  revealActiveItem() {
    const item = this.element.querySelector("[role=tab].active")
    if (!item || item.getClientRects().length === 0) return

    this.revealObserver.disconnect()
    const container = this.scrollContainer()
    if (!container) return

    const itemRect = item.getBoundingClientRect()
    const containerRect = container.getBoundingClientRect()
    if (
      itemRect.top >= containerRect.top &&
      itemRect.bottom <= containerRect.bottom
    )
      return

    // Scroll the list, not the page we're embedded in
    container.scrollTop +=
      itemRect.top -
      containerRect.top -
      (container.clientHeight - itemRect.height) / 2
  }

  // The nearest ancestor that scrolls the list, if it is long enough to need scrolling
  scrollContainer() {
    for (let el = this.element.parentElement; el; el = el.parentElement) {
      const { overflowY } = getComputedStyle(el)
      if (
        ["auto", "scroll"].includes(overflowY) &&
        el.scrollHeight > el.clientHeight
      )
        return el
    }
  }

  // Draws the list from the IIIF manifest once it has loaded. The viewer opens on the
  // selected file, or on the first one when none was selected or it is not in the manifest.
  draw(evt) {
    const items = contentListItems(evt.detail, this.formatsValue)
    const selected =
      items.find(item => item.fileUri === this.selectedFileUrlValue) || items[0]
    this.element.innerHTML = items
      .map(item =>
        new Thumbnail({ ...item, isSelected: item === selected }).build(),
      )
      .join("")
  }

  // Show a different file when the user selects it in the list.
  // Sends an event that tells the viewer (e.g. MediaWrapperController, FileAuthController) to display it.
  show(evt) {
    evt.preventDefault()
    const item = evt.currentTarget
    window.dispatchEvent(
      new CustomEvent("thumbnail-clicked", {
        detail: { fileUri: item.dataset.url },
      }),
    )

    this.listItemTargets.forEach(target => this.unsetActive(target))
    this.setActive(item)
  }

  setActive(target) {
    target.setAttribute("aria-selected", true)
    target.classList.add("active")
  }

  unsetActive(target) {
    target.setAttribute("aria-selected", false)
    target.classList.remove("active")
  }
}
