import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static outlets = ["content-list"]

  // Select the item before (offset -1) or after (offset 1) the active one in the content list
  prevNextMedia(evt) {
    const items = this.contentListOutlet.listItemTargets
    const active = items.findIndex(item => item.classList.contains("active"))
    items[active + evt.params.offset].click()
  }
}
