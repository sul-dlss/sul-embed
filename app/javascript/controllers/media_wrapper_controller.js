import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = []
  static values = {
    fileUri: String,
  }

  toggleVisibility(event) {
    this.element.hidden = this.fileUriValue !== event.detail.fileUri
    this.pauseAllMedia()
  }

  // switch transcript to this media object if it is the one now shown.
  pauseAllMedia() {
    const mediaObject = this.element.querySelector("hlsjs-video")
    if (mediaObject) {
      mediaObject.pause()
      if (!this.element.hidden) {
        window.dispatchEvent(
          new CustomEvent("switch-transcript", { detail: mediaObject }),
        )
      }
    }
  }
}
