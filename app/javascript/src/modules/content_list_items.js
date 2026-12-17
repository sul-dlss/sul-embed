// Builds the entries of the companion window's content list from a IIIF v3 manifest.
// Each canvas whose painted file has one of the given formats becomes an entry.
// Called by content_list_controller.js; thumbnail.js draws each entry.

// Images are still on IIIF Auth v1, which names the kind of access in the profile
const AUTH_V1_ACCESS_TYPES = {
  "http://iiif.io/api/auth/1/login": "stanford",
  "http://iiif.io/api/auth/1/external": "location-based",
}

// @param {Object} manifest a IIIF v3 manifest
// @param {Array<String>} formats prefixes of the media types to list, e.g. "application/pdf" or "video/"
export default function contentListItems(manifest, formats) {
  return manifest.items.flatMap(canvas => {
    const file = paintedResource(canvas)
    if (!formats.some(format => file.format.startsWith(format))) return []

    const access = accessType(file)
    return [
      {
        fileUri: file.id,
        fileLabel: firstValue(canvas.label),
        thumbnailUrl: thumbnailUrl(canvas, file),
        defaultIcon: defaultIcon(file.format),
        isStanfordOnly: access === "stanford",
        isLocationRestricted: access === "location-based",
      },
    ]
  })
}

function paintedResource(canvas) {
  return canvas.items[0].items.find(
    annotation => annotation.motivation === "painting",
  ).body
}

// The access type purl puts on the access service for restricted files: "stanford" or "location-based".
// Like AuthorizationClient, treats a file without services as public.
function accessType(file) {
  if (!file.service) return undefined

  const probe = file.service.find(
    service => service.type === "AuthProbeService2",
  )
  if (probe)
    return probe.service.find(service => service.accessType)?.accessType

  const profile = imageService(file)?.services?.[0]?.profile
  return AUTH_V1_ACCESS_TYPES[profile]
}

// An image is its own thumbnail; audio and video carry theirs on a placeholder or accompanying canvas
// The 74,73 size accounts for the additional pixel size returned by the image server
function thumbnailUrl(canvas, file) {
  const image = file.type === "Image" ? file : thumbnailResource(canvas)
  if (!image) return null

  return `${imageService(image).id}/square/74,73/0/default.jpg`
}

function thumbnailResource(canvas) {
  const thumbnailCanvas = canvas.placeholderCanvas || canvas.accompanyingCanvas
  return thumbnailCanvas && paintedResource(thumbnailCanvas)
}

function imageService(image) {
  return image.service.find(service => service.type.startsWith("ImageService"))
}

// The CSS class for the icon shown when there is no thumbnail
function defaultIcon(format) {
  if (format === "application/pdf") return "pdf-thumbnail-icon"
  if (format.startsWith("audio/")) return "audio-thumbnail-icon"
  if (format.startsWith("image/")) return "image-thumbnail-icon"
  return "video-thumbnail-icon"
}

// IIIF labels are language maps, e.g. { "en": ["Program notes"] }
function firstValue(languageMap) {
  return Object.values(languageMap)[0][0]
}
