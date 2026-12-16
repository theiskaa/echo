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

  @Test("a picture drawn before its start shows, names its display once that comes, and drawn again changes nothing")
  func drawBeforeStart() {
    var watching = Watching(name: "work")
    let first = watching.drew(generation: 1)
    #expect(first)
    #expect(watching.pictureShown)
    #expect(watching.drawnGeneration == 1)
    #expect(watching.drawnDisplay == nil)
    let again = watching.drew(generation: 1)
    #expect(!again)
    watching.pictureStarted(StreamStarted(generation: 1, display: 3, width: 10, height: 10))
    #expect(watching.drawnDisplay == 3)
    let afterStart = watching.drew(generation: 1)
    #expect(!afterStart)
  }

  @Test("a picture started before it draws names its display as it draws, and past a new start only the new one counts")
  func startBeforeDraw() {
    var watching = Watching(name: "work")
    watching.pictureStarted(StreamStarted(generation: 1, display: 3, width: 10, height: 10))
    #expect(watching.drawnDisplay == nil)
    let first = watching.drew(generation: 1)
    #expect(first)
    #expect(watching.drawnDisplay == 3)
    watching.pictureStarted(StreamStarted(generation: 2, display: 4, width: 10, height: 10))
    #expect(watching.drawnDisplay == nil)
    #expect(watching.drawnGeneration == 1)
    let oldAfterNew = watching.drew(generation: 1)
    #expect(!oldAfterNew)
    #expect(watching.drawnDisplay == nil)
    let newDrawn = watching.drew(generation: 2)
    #expect(newDrawn)
    #expect(watching.drawnGeneration == 2)
    #expect(watching.drawnDisplay == 4)
  }

  @Test("a picture of an earlier generation that lands late leaves where input goes as the newest drawn said")
  func lateGenerationKeepsDisplay() {
    var watching = Watching(name: "work")
    watching.pictureStarted(StreamStarted(generation: 1, display: 3, width: 10, height: 10))
    watching.pictureStarted(StreamStarted(generation: 2, display: 3, width: 10, height: 10))
    _ = watching.drew(generation: 2)
    #expect(watching.drawnDisplay == 3)
    let late = watching.drew(generation: 1)
    #expect(!late)
    #expect(watching.drawnGeneration == 2)
    #expect(watching.drawnDisplay == 3)
    var wrapped = Watching(name: "work")
    wrapped.pictureStarted(StreamStarted(generation: UInt32.max, display: 4, width: 10, height: 10))
    _ = wrapped.drew(generation: UInt32.max)
    wrapped.pictureStarted(StreamStarted(generation: 0, display: 4, width: 10, height: 10))
    _ = wrapped.drew(generation: 0)
    let beforeWrap = wrapped.drew(generation: UInt32.max)
    #expect(!beforeWrap)
    #expect(wrapped.drawnGeneration == 0)
    #expect(wrapped.drawnDisplay == 4)
  }

  @Test("a picture that never drew is cleared only by a draw, which counts as a change though it showed before")
  func neverDrewClearedByDraw() {
    var watching = Watching(name: "work")
    let first = watching.drew(generation: 1)
    #expect(first)
    watching.neverDrew()
    watching.pictureDecoded()
    #expect(watching.cantDecode)
    let drawnAfterNever = watching.drew(generation: 1)
    #expect(drawnAfterNever)
    #expect(!watching.cantDecode)
    watching.couldntDecode()
    let drawnAfterFailure = watching.drew(generation: 1)
    #expect(!drawnAfterFailure)
    #expect(watching.cantDecode)
  }

  @Test("an ask for the picture again that ran out shows its problem again, and one answered in time changes nothing")
  func retryLapses() {
    var failed = Watching(name: "work")
    failed.note(.pictureFailed)
    failed.retry()
    let lapsed = failed.retryLapsed(problem: .pictureFailed, cantDecode: false)
    #expect(lapsed)
    #expect(!failed.retrying)
    #expect(failed.pictureProblem == .pictureFailed)
    let lapsedAgain = failed.retryLapsed(problem: .pictureFailed, cantDecode: false)
    #expect(!lapsedAgain)
    var undecoded = Watching(name: "work")
    undecoded.couldntDecode()
    undecoded.retry()
    let undecodedLapsed = undecoded.retryLapsed(problem: nil, cantDecode: true)
    #expect(undecodedLapsed)
    #expect(undecoded.cantDecode)
    #expect(undecoded.pictureProblem == nil)
    var answered = Watching(name: "work")
    answered.note(.pictureFailed)
    answered.retry()
    answered.pictureStarted(StreamStarted(generation: 2, display: 1, width: 10, height: 10))
    let answeredLapsed = answered.retryLapsed(problem: .pictureFailed, cantDecode: false)
    #expect(!answeredLapsed)
    #expect(answered.pictureProblem == nil)
  }
}
