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

const buildController = ({
  start,
  cued = true,
  smallViewport = false,
} = {}) => {
  const controller = Object.create(TranscriptController.prototype)
  controller.element = document.createElement("div")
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

  // The sidebar content the transcript scrolls within
  controller.scroller = document.createElement("div")
  controller.scroller.className = "left-drawer-content"
  controller.scroller.append(controller.outletTarget)

  // The player sits inside the media-player element, which carries the start time it was cued to
  const playerContainer = document.createElement("div")
  if (cued) playerContainer.dataset.mediaPlayerStartValue = start
  controller.player = document.createElement("div")
  playerContainer.append(controller.player)

  controller.buttonTarget = document.createElement("button")
  controller.tab = { switch: vi.fn() }
  controller.companionWindow = {
    openLeftDrawer: vi.fn(),
    isSmallViewportWidth: () => smallViewport,
  }
  controller.application = {
    getControllerForElementAndIdentifier: (element, identifier) => {
      if (element === controller.buttonTarget && identifier === "tab")
        return controller.tab
      if (element === controller.element && identifier === "companion-window")
        return controller.companionWindow
      return null
    },
  }
  return controller
}

const highlighted = controller =>
  controller.outletTarget.querySelector(".highlight")?.dataset.cueStartValue

describe("TranscriptController", () => {
  describe("transcriptLanguage", () => {
    // Captions are language codes, with a trailing * marking the ones the player shows on load
    const build = ({ language, captions }) => {
      const controller = Object.create(TranscriptController.prototype)
      controller.hasLanguageValue = language !== undefined
      controller.languageValue = language
      controller.connect()
      controller.captions = captions.map(code => ({
        language: code.replace("*", ""),
        default: code.endsWith("*"),
      }))
      return controller
    }

    it("is the first language when none was requested and the player shows no captions", () => {
      expect(build({ captions: ["de", "en"] }).transcriptLanguage).toEqual("de")
    })

    it("is the language of the captions the player shows when none was requested", () => {
      expect(build({ captions: ["de", "en*"] }).transcriptLanguage).toEqual(
        "en",
      )
    })

    it("is the requested language", () => {
      expect(
        build({ language: "en", captions: ["de*", "en"] }).transcriptLanguage,
      ).toEqual("en")
    })

    it("is the language of the captions the player shows when the media has no captions in the requested one", () => {
      expect(
        build({ language: "fr", captions: ["de", "en*"] }).transcriptLanguage,
      ).toEqual("en")
    })
  })

  describe("captionFor", () => {
    const build = captions => {
      const controller = Object.create(TranscriptController.prototype)
      controller.captions = captions
      return controller
    }
    const auto = { language: "en", label: "English (auto-generated)" }
    const people = { language: "en", label: "English" }

    it("prefers the captions the player shows when there are several in the language", () => {
      const controller = build([auto, { ...people, default: true }])

      expect(controller.captionFor("en").label).toEqual("English")
    })

    it("is the first in the language when the player shows none of them", () => {
      const controller = build([
        auto,
        people,
        { language: "de", default: true },
      ])

      expect(controller.captionFor("en")).toBe(auto)
    })

    it("is nothing when there are no captions in the language", () => {
      expect(build([auto]).captionFor("fr")).toBeUndefined()
    })
  })

  describe("highlightCue", () => {
    const build = ({ autoscroll }) => {
      const controller = buildController()
      controller.autoscrollTarget = { checked: autoscroll }
      return controller
    }

    it("highlights the cue being spoken, and scrolls to it with autoscroll on", () => {
      const controller = build({ autoscroll: true })

      controller.highlightCue({ detail: 92 })

      expect(highlighted(controller)).toEqual("90.4")
      const cue = controller.outletTarget.querySelector(".highlight")
      expect(cue.scrollIntoView).toHaveBeenCalledWith({
        behavior: "smooth",
        block: "nearest",
        inline: "nearest",
      })
    })

    it("does not scroll with autoscroll off", () => {
      const controller = build({ autoscroll: false })

      controller.highlightCue({ detail: 92 })

      expect(highlighted(controller)).toEqual("90.4")
      const cue = controller.outletTarget.querySelector(".highlight")
      expect(cue.scrollIntoView).not.toHaveBeenCalled()
    })
  })

  describe("showStart", () => {
    it("does nothing when no start time was requested", () => {
      const controller = buildController()

      controller.showStart()

      expect(controller.tab.switch).not.toHaveBeenCalled()
      expect(controller.companionWindow.openLeftDrawer).not.toHaveBeenCalled()
      expect(highlighted(controller)).toBeUndefined()
    })

    it("opens the transcript and highlights the cue that starts at the requested time", () => {
      const controller = buildController({ start: 95 })

      controller.showStart()

      expect(controller.companionWindow.openLeftDrawer).toHaveBeenCalledOnce()
      expect(controller.tab.switch).toHaveBeenCalledOnce()
      expect(highlighted(controller)).toEqual("95")
    })

    it("scrolls only the transcript to center the cue, not the page around it", () => {
      const controller = buildController({ start: 95 })
      const { scroller } = controller
      const cue = controller.outletTarget.querySelector(
        '[data-cue-start-value="95"]',
      )
      scroller.getBoundingClientRect = () => ({ top: 100 })
      Object.defineProperty(scroller, "clientHeight", { value: 400 })
      scroller.scrollTop = 50
      cue.getBoundingClientRect = () => ({ top: 700 })
      Object.defineProperty(cue, "offsetHeight", { value: 20 })

      controller.showStart()

      // The cue is 600px below the top of what's showing: scroll that far, less the 190px that
      // puts it in the middle of the 400px tall transcript
      expect(scroller.scrollTop).toEqual(460)
      expect(cue.scrollIntoView).not.toHaveBeenCalled()
    })

    it("leaves the sidebar closed on small screens", () => {
      const controller = buildController({ start: 95, smallViewport: true })

      controller.showStart()

      expect(controller.companionWindow.openLeftDrawer).not.toHaveBeenCalled()
      expect(controller.tab.switch).toHaveBeenCalledOnce()
      expect(highlighted(controller)).toEqual("95")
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

      expect(controller.companionWindow.openLeftDrawer).not.toHaveBeenCalled()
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
