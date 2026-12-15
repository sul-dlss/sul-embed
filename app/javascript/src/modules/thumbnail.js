// This draws an entry in the content list of the companion window component
// Called by content_list_controller.js with data from Embed::ContentListItem
export default class {
  constructor({
    fileUri,
    isStanfordOnly,
    thumbnailUrl,
    defaultIcon,
    isLocationRestricted,
    isSelected,
    fileLabel,
  }) {
    this.fileUri = fileUri
    this.isStanfordOnly = isStanfordOnly
    this.thumbnailUrl = thumbnailUrl
    this.defaultIcon = defaultIcon
    this.isLocationRestricted = isLocationRestricted
    this.isSelected = isSelected
    this.fileLabel = fileLabel
  }

  build(index) {
    const activeClass = this.isSelected ? "active" : ""
    let labelClass = "text"
    let stanfordOnlyScreenreaderText = ""
    if (this.isStanfordOnly) {
      labelClass += " sul-embed-thumb-stanford-only"
      stanfordOnlyScreenreaderText =
        '<span class="visually-hidden">Stanford only</span>'
    }

    let thumbnailIcon
    if (this.thumbnailUrl) {
      thumbnailIcon = `<img data-controller="image" data-action="error->image#handleError auth-success@window->image#updateImage" class="square-icon" src="${escapeHtml(this.thumbnailUrl)}" alt="" />`
    } else {
      thumbnailIcon = `<i class="${this.defaultIcon} default-thumbnail-icon"></i>`
    }

    let restrictedTextMarkup = ""
    let maxFileLabelLength = 45
    if (this.isLocationRestricted) {
      const restrictedText = "(Restricted)"
      restrictedTextMarkup = `<span class="sul-embed-location-restricted-text">${restrictedText}</span>`
      maxFileLabelLength -= restrictedText.length
    }

    return `<li class="content-list-item ${activeClass}" data-action="click->content-list#show keydown.enter->content-list#show"
                data-content-list-target="listItem" data-content-list-index-param="${index}"
                data-url="${escapeHtml(this.fileUri)}"
                aria-controls="main-display" role="tab" tabindex="0" aria-selected="${this.isSelected}">
        ${thumbnailIcon}
        <span class="${labelClass} su-underline">
          ${stanfordOnlyScreenreaderText}${restrictedTextMarkup}
          ${this.truncateWithEllipsis(this.fileLabel, maxFileLabelLength)}
        </span>
      </li>`
  }

  truncateWithEllipsis(text, maxLen) {
    return (
      escapeHtml(text.substr(0, maxLen - 1)) +
      (text.length > maxLen ? "&hellip;" : "")
    )
  }
}

function escapeHtml(text) {
  const span = document.createElement("span")
  span.textContent = text
  return span.innerHTML.replaceAll('"', "&quot;")
}
