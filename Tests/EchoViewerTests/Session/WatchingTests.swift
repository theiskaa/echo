import EchoViewer
import EchoWire
import Testing

struct WatchingTests {
  @Test("a lock and its unlocking never hide that the Mac lets this one only watch")
  func lockKeepsWatchOnly() {
    var watching = Watching(name: "work")
    watching.note(.watchOnly)
    watching.note(.locked)
    watching.note(.unlocked)
    #expect(watching.control == .watchOnly)
    #expect(!watching.locked)
  }

  @Test("control comes back after Accessibility is turned on there")
  func controlBack() {
    var watching = Watching(name: "work")
    watching.note(.accessibilityOff)
    #expect(watching.control == .needsAccessibility)
    watching.note(.controlBack)
    #expect(watching.control == .allowed)
  }

  private let builtIn = DisplayInfo(
    id: 1,
    name: "Built-in",
    pixelWidth: 3024,
    pixelHeight: 1964,
    pointWidth: 1512,
    pointHeight: 982
  )
  private let studio = DisplayInfo(
    id: 2,
    name: "Studio",
    pixelWidth: 5120,
    pixelHeight: 2880,
    pointWidth: 2560,
    pointHeight: 1440
  )

  @Test("a picture problem lasts until a picture starts")
  func pictureProblem() {
    var watching = Watching(name: "work")
    watching.note(.pictureFailed)
    #expect(watching.pictureProblem == .pictureFailed)
    watching.pictureStarted(StreamStarted(generation: 1, display: 1, width: 10, height: 10))
    #expect(watching.pictureProblem == nil)
  }

  @Test("a picture started is the display drawn only once a picture of its own generation drew, before it or after")
  func drawnDisplayForgotten() {
    var watching = Watching(name: "work")
    watching.drawnGeneration = 2
    watching.pictureStarted(StreamStarted(generation: 2, display: 1, width: 10, height: 10))
    #expect(watching.drawnDisplay == 1)
    watching.pictureStarted(StreamStarted(generation: 3, display: 2, width: 10, height: 10))
    #expect(watching.drawnDisplay == nil)
    watching.pictureStarted(StreamStarted(generation: 4, display: 1, width: 10, height: 10))
    #expect(watching.drawnDisplay == nil)
  }

  @Test("the first display shows until another is chosen, and a started stream names the display shown")
  func displays() throws {
    var watching = Watching(name: "work")
    watching.describe(Displays(firstOf: [builtIn, studio]))
    #expect(watching.display == builtIn)
    watching.pictureStarted(StreamStarted(generation: 2, display: 2, width: 10, height: 10))
    #expect(watching.display == studio)
    watching.describe(Displays(firstOf: [builtIn, studio]))
    #expect(watching.display == studio)
    watching.describe(Displays(firstOf: [builtIn]))
    #expect(watching.display == builtIn)
  }

  @Test("an ended session and a blocked clipboard are kept")
  func events() {
    var watching = Watching(name: "work")
    watching.note(.clipboardNotAllowed)
    watching.note(.ended)
    #expect(watching.clipboardNotAllowed)
    #expect(watching.ended)
  }

  @Test("trying again sets every picture problem aside until the picture starts or fails again")
  func retry() {
    var watching = Watching(name: "work")
    watching.note(.pictureFailed)
    watching.retry()
    #expect(watching.pictureProblem == nil)
    #expect(watching.retrying)
    watching.note(.pictureFailed)
    #expect(!watching.retrying)
    watching.couldntDecode()
    watching.retry()
    #expect(!watching.cantDecode)
    watching.pictureStarted(StreamStarted(generation: 2, display: 1, width: 800, height: 500))
    #expect(!watching.retrying)
  }

  @Test("a picture that never drew says so until one draws, however many key frames decode meanwhile")
  func neverDrew() {
    var watching = Watching(name: "work")
    watching.neverDrew()
    #expect(watching.cantDecode)
    watching.pictureDecoded()
    #expect(watching.cantDecode)
    watching.pictureDrew()
    #expect(!watching.cantDecode)
    watching.couldntDecode()
    watching.pictureDrew()
    #expect(watching.cantDecode)
    watching.pictureDecoded()
    #expect(!watching.cantDecode)
  }

  @Test("the shown display takes its new size when its mode changes there")
  func newMode() {
    var watching = Watching(name: "work")
    watching.describe(Displays(firstOf: [builtIn, studio]))
    var bigger = builtIn
    bigger.pixelWidth = builtIn.pixelWidth * 2
    watching.describe(Displays(firstOf: [bigger, studio]))
    #expect(watching.display == bigger)
  }

  @Test("sound may play only beside a display's live picture: losing it, a retry, a lock or a quiet Mac stop it")
  func soundBesideLivePicture() {
    var live = Watching(name: "Studio")
    #expect(!live.soundMayPlay)
    live.display = builtIn
    #expect(live.soundMayPlay)
    var gone = live
    gone.display = nil
    var retried = live
    retried.retrying = true
    var locked = live
    locked.note(.locked)
    var failed = live
    failed.note(.pictureFailed)
    var undecoded = live
    undecoded.couldntDecode()
    var quiet = live
    quiet.silent = true
    var ended = live
    ended.note(.ended)
    for paused in [gone, retried, locked, failed, undecoded, quiet, ended] {
      #expect(!paused.soundMayPlay)
    }
  }

  @Test("sound keeps playing as control comes and goes, and as the Mac's display is resized and its picture restarts")
  func soundThroughControlAndResize() {
    var watching = Watching(name: "Studio")
    watching.describe(Displays(firstOf: [builtIn, studio]))
    #expect(watching.soundMayPlay)
    watching.note(.accessibilityOff)
    #expect(watching.soundMayPlay)
    watching.note(.controlBack)
    watching.note(.watchOnly)
    #expect(watching.soundMayPlay)
    var bigger = builtIn
    bigger.pixelWidth = builtIn.pixelWidth * 2
    watching.describe(Displays(firstOf: [bigger, studio]))
    #expect(watching.soundMayPlay)
    watching.pictureStarted(StreamStarted(generation: 2, display: bigger.id, width: 3024, height: 1964))
    #expect(watching.soundMayPlay)
  }
}
