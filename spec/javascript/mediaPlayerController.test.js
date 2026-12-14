import MediaPlayerController from "../../app/javascript/controllers/media_player_controller.js"

const FILE = "https://stacks.stanford.edu/file/bc123df4567/abc_123.mp4"

// A stand-in for the hlsjs-video element: the controller only sets properties on it and listens
// for its media events.
const buildPlayer = () => {
  const player = document.createElement("div")
  player.dataset.mediaSrc = FILE
  player.dataset.contentType = "video/mp4"
  player.currentTime = 0
  player.duration = 600
  return player
}

const buildController = (values = {}) => {
  const controller = Object.create(MediaPlayerController.prototype)
  controller.uriValue = FILE
  controller.hasStartValue = false
  Object.entries(values).forEach(([name, value]) => {
    controller[`${name}Value`] = value
    controller[`has${name[0].toUpperCase()}${name.slice(1)}Value`] = true
  })
  controller.player = buildPlayer()
  controller.listenerAbort = new AbortController()
  return controller
}

const initialize = controller =>
  controller.initializePlayer({ detail: { fileUri: FILE } })

const loadMetadata = controller =>
  controller.player.dispatchEvent(new Event("loadedmetadata"))

describe("MediaPlayerController", () => {
  describe("initializePlayer", () => {
    it("plays from the beginning when no start time was requested", () => {
      const controller = buildController()

      initialize(controller)
      loadMetadata(controller)

      expect(controller.player.src).toEqual(FILE)
      expect(controller.player.currentTime).toEqual(0)
    })

    it("cues the media to the start time once it has loaded", () => {
      const controller = buildController({ start: 90 })

      initialize(controller)
      expect(controller.player.currentTime).toEqual(0)

      loadMetadata(controller)
      expect(controller.player.currentTime).toEqual(90)
    })

    it("does not cue past the end of the media", () => {
      const controller = buildController({ start: 9000 })

      initialize(controller)
      loadMetadata(controller)

      expect(controller.player.currentTime).toEqual(600)
    })

    it("keeps its source when the media is authorized again", () => {
      const controller = buildController({ start: 90 })

      controller.initializePlayer({
        detail: { fileUri: FILE, location: "https://example.com/1.m3u8" },
      })
      loadMetadata(controller)
      controller.player.currentTime = 200

      // Coming back to this media from the content list authorizes it again
      controller.initializePlayer({
        detail: { fileUri: FILE, location: "https://example.com/2.m3u8" },
      })
      loadMetadata(controller)

      expect(controller.player.src).toEqual("https://example.com/1.m3u8")
      expect(controller.player.currentTime).toEqual(200)
    })

    it("ignores media meant for another player", () => {
      const controller = buildController({ start: 90 })

      controller.initializePlayer({
        detail: { fileUri: "https://example.com/other.mp4" },
      })
      loadMetadata(controller)

      expect(controller.player.currentTime).toEqual(0)
    })
  })
})
