import TranscriptController from "../../app/javascript/controllers/transcript_controller.js"

const CUES = [
  { startTime: 80.2, endTime: 90.4 },
  { startTime: 90.4, endTime: 95 },
  { startTime: 95, endTime: 100 },
]

const buildTranscript = () => ({
  cues: CUES,
  cueStartTimes: CUES.map(cue => cue.startTime),
  minStartTime: 80.2,
  lastCueEndTime: 100,
})

const buildController = ({ start, cued = true } = {}) => {
  const controller = Object.create(TranscriptController.prototype)
  controller.hasStartValue = start !== undefined
  controller.startValue = start

  controller.outletTarget = document.createElement("div")
  controller.outletTarget.innerHTML = CUES.map(
    cue => `<span class="cue" data-cue-start-value="${cue.startTime}"></span>`,
  ).join("")
  controller.outletTarget
    .querySelectorAll("span")
    .forEach(span => (span.scrollIntoView = vi.fn()))
  controller.renderedTranscript = buildTranscript()

  // The player sits inside the media-player element, which carries the start time it was cued to
  const playerContainer = document.createElement("div")
  if (cued) playerContainer.dataset.mediaPlayerStartValue = start
  controller.player = document.createElement("div")
  playerContainer.append(controller.player)

  controller.buttonTarget = document.createElement("button")
  controller.tab = { switch: vi.fn() }
  controller.application = {
    getControllerForElementAndIdentifier: (element, identifier) =>
      element === controller.buttonTarget && identifier === "tab"
        ? controller.tab
        : null,
  }
  return controller
}

const highlighted = controller =>
  controller.outletTarget.querySelector(".highlight")?.dataset.cueStartValue

describe("TranscriptController", () => {
  describe("transcriptLanguage", () => {
    const build = ({ language, captions }) => {
      const controller = Object.create(TranscriptController.prototype)
      controller.hasLanguageValue = language !== undefined
      controller.languageValue = language
      controller.connect()
      controller.captions = captions.map(code => ({ language: code }))
      return controller
    }

    it("is the first language when none was requested", () => {
      expect(build({ captions: ["de", "en"] }).transcriptLanguage).toEqual("de")
    })

    it("is the requested language", () => {
      expect(
        build({ language: "en", captions: ["de", "en"] }).transcriptLanguage,
      ).toEqual("en")
    })

    it("is the first language when the media has no captions in the requested one", () => {
      expect(
        build({ language: "fr", captions: ["de", "en"] }).transcriptLanguage,
      ).toEqual("de")
    })
  })

  describe("showStart", () => {
    it("does nothing when no start time was requested", () => {
      const controller = buildController()

      controller.showStart()

      expect(controller.tab.switch).not.toHaveBeenCalled()
      expect(highlighted(controller)).toBeUndefined()
    })

    it("opens the transcript and highlights the cue that starts at the requested time", () => {
      const controller = buildController({ start: 95 })

      controller.showStart()

      expect(controller.tab.switch).toHaveBeenCalledOnce()
      expect(highlighted(controller)).toEqual("95")
      const cue = controller.outletTarget.querySelector(".highlight")
      expect(cue.scrollIntoView).toHaveBeenCalledWith({ block: "center" })
    })

    it("highlights the cue that starts at a fractional requested time", () => {
      const controller = buildController({ start: 90.4 })

      controller.showStart()

      expect(highlighted(controller)).toEqual("90.4")
    })

    it("highlights the cue being spoken at the requested time", () => {
      const controller = buildController({ start: 85 })

      controller.showStart()

      expect(highlighted(controller)).toEqual("80.2")
    })

    it("ignores media that was not cued to the start time", () => {
      const controller = buildController({ start: 95, cued: false })

      controller.showStart()

      expect(controller.tab.switch).not.toHaveBeenCalled()
      expect(highlighted(controller)).toBeUndefined()
    })

    it("only happens once", () => {
      const controller = buildController({ start: 95 })

      controller.showStart()
      controller.showStart()

      expect(controller.tab.switch).toHaveBeenCalledOnce()
    })
  })
})
