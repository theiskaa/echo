import EchoLink
import EchoTestSupport
import EchoUI
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

@MainActor
struct ViewerPresenterPictureTests {
  private func chrome(
    _ phase: VisitPhase,
    here: Here = .mac,
    named name: String = "work",
    _ change: (inout ChromeFacts) -> Void = { _ in }
  ) -> ViewerChromeState {
    var facts = ChromeFacts.sample(phase, here: here, named: name)
    change(&facts)
    return ViewerPresenter.chrome(facts)
  }

  @Test("a picture opens watching; controlling turns the dot blue")
  func picture() {
    let watched = chrome(.connected(.sample()))
    #expect(watched.hasPicture)
    #expect(watched.message == nil)
    #expect(watched.mode == .watching)
    #expect(watched.dot == .live)
    let controlling = chrome(.connected(.sample())) { $0.mode = .controlling }
    #expect(controlling.mode == .controlling)
    #expect(controlling.dot == .acting)
    #expect(controlling.status == ViewerWords.controlling)
  }

  @Test("without Accessibility there, the picture shows, Control is greyed out and a note says why")
  func watchOnly() {
    let state = chrome(.connected(.sample(.accessibilityOff))) { $0.mode = .controlling }
    #expect(state.hasPicture)
    #expect(!state.canControl)
    #expect(state.mode == .watching)
    #expect(state.note == ViewerWords.needsAccessibility("work"))
    #expect(chrome(.connected(.sample(.controlBack))).canControl)
  }

  @Test("Watch, Control and the control note name the shortcut chosen, Watch and Control only while it switches")
  func modeHelp() {
    let controllable = chrome(.connected(.sample(.controlBack))) {
      $0.keys = "⌃⌥C"
      $0.keysCapped = "⌃⌥ C"
    }
    #expect(controllable.watchHelp == ViewerWords.modeHelp(ViewerWords.watch, keys: "⌃⌥C"))
    #expect(controllable.controlHelp == ViewerWords.modeHelp(ViewerWords.control, keys: "⌃⌥C"))
    #expect(controllable.controlNote.keys == "⌃⌥ C")
    #expect(chrome(.connected(.sample(.watchOnly))).watchHelp == ViewerWords.watch)
  }

  @Test("the one button for watch and control hints the mode it switches to with the shortcut, and greyed says why")
  func modeHint() {
    let watched = chrome(.connected(.sample(.controlBack))) { $0.keys = "⌃⌥C" }
    #expect(watched.modeHint == ViewerWords.modeHint(to: ViewerWords.control, keys: "⌃⌥C"))
    let controlling = chrome(.connected(.sample(.controlBack))) {
      $0.mode = .controlling
      $0.keys = "⌃⌥C"
    }
    #expect(controlling.modeHint == ViewerWords.modeHint(to: ViewerWords.watch, keys: "⌃⌥C"))
    #expect(chrome(.connected(.sample(.accessibilityOff))).modeHint == ViewerWords.needsAccessibility("work"))
  }

  @Test("greyed Control explains itself with the note's words")
  func greyedControlHelp() {
    #expect(chrome(.connected(.sample(.watchOnly))).controlHelp == ViewerWords.watchOnly("work"))
    #expect(chrome(.connected(.sample(.accessibilityOff))).controlHelp == ViewerWords.needsAccessibility("work"))
    #expect(chrome(.reconnecting(.sample(.watchOnly))).controlHelp == ViewerWords.control)
  }

  @Test("a lock over a watch-only Mac keeps it watch only once unlocked")
  func lockedWatchOnly() {
    var watching = Watching.sample(.watchOnly)
    watching.note(.locked)
    watching.note(.unlocked)
    let state = chrome(.connected(watching)) { $0.mode = .controlling }
    #expect(!state.canControl)
    #expect(state.mode == .watching)
  }

  @Test("a locked Mac is a wait in orange")
  func locked() {
    let state = chrome(.connected(.sample(.locked)))
    #expect(!state.hasPicture)
    #expect(state.dot == .waiting)
    #expect(state.trailing == ViewerWords.disconnect)
    #expect(state.message?.title == ViewerWords.locked("work"))
    #expect(state.message?.badge == ViewerBadge(symbol: ViewerFigure.locked, tone: .waiting))
    #expect(state.message?.waiting == ViewerWords.waitingToUnlock("work"))
  }

  @Test("Screen Recording off there is a wait, in orange, with no button")
  func screenRecordingOff() {
    let state = chrome(.connected(.sample(.screenRecordingOff)))
    #expect(state.status == ViewerWords.waitingTitle("work"))
    #expect(state.dot == .waiting)
    #expect(state.trailing == ViewerWords.disconnect)
    let message = state.message
    #expect(message?.title == ViewerWords.noPicture("work"))
    #expect(message?.badge == ViewerBadge(symbol: ViewerFigure.recording, tone: .waiting))
    #expect(message?.waiting == ViewerWords.waitingFor("work"))
    #expect(message?.action == nil)
    #expect(message?.secondary == nil)
  }

  @Test("an end while Screen Recording was off there shows Echo reopening there, not a paused picture")
  func reopening() {
    var quitting = Watching.sample(.screenRecordingOff, drawn: false)
    quitting.note(.ended)
    let state = chrome(.reconnecting(quitting))
    #expect(!state.hasPicture)
    #expect(state.reconnecting == nil)
    #expect(state.status == ViewerWords.reconnectingState)
    #expect(state.trailing == ViewerWords.disconnect)
    #expect(state.message?.title == ViewerWords.reopening("work"))
    #expect(state.message?.badge == ViewerBadge(symbol: ViewerFigure.reopening, tone: .waiting))
    #expect(state.message?.waiting == ViewerWords.reconnecting)
    let reopened = ViewerPresenter.shown(.connected(.sample(drawn: false)), paused: quitting)
    #expect(chrome(reopened).message?.title == ViewerWords.reopening("work"))
  }

  @Test("a picture that stopped there offers Try Again with a help line; one this Mac couldn't show draws this Mac")
  func pictureStopped() {
    let stopped = chrome(.connected(.sample(.pictureFailed))).message
    #expect(stopped?.title == ViewerWords.pictureStopped("work"))
    #expect(stopped?.device == ChromeFacts.there)
    #expect(stopped?.action == ViewerAction(title: ViewerWords.tryAgain, event: .retryPicture, isDefault: true))
    #expect(stopped?.help == ViewerWords.pictureStoppedHelp("work"))
    var failed = Watching.sample()
    failed.couldntDecode()
    let undecoded = chrome(.connected(failed)).message
    #expect(undecoded?.title == ViewerWords.cantDecode("work", here: .mac))
    #expect(undecoded?.device == ChromeFacts.here)
    #expect(undecoded?.action?.event == .retryPicture)
    #expect(undecoded?.help == ViewerWords.cantDecodeHelp(.mac))
  }

  @Test("asking for the picture again shows it coming, at once")
  func retryShowsConnecting() {
    var failed = Watching.sample()
    failed.couldntDecode()
    failed.retry()
    #expect(chrome(.connected(failed)) { $0.connectingShown = false }.message?.title == ViewerWords.connecting("work"))
    #expect(!chrome(.connected(failed)).hasPicture)
  }

  @Test("reconnecting keeps the paused picture, watching only, with the chip")
  func reconnecting() {
    let state = chrome(.reconnecting(.sample())) { $0.mode = .controlling }
    #expect(state.hasPicture)
    #expect(state.mode == .watching)
    #expect(state.reconnecting == ViewerWords.reconnecting)
  }

  @Test("a pause leaves Watch · Control as it was while control comes back, and Control waits for the picture else")
  func pauseKeepsTheChoice() {
    let live = chrome(.connected(.sample())) { $0.mode = .controlling }
    let returning = chrome(.reconnecting(.sample())) { $0.mode = .controlling }
    #expect(returning.canControl == live.canControl)
    #expect(returning.chosen == live.chosen)
    var silent = Watching.sample()
    silent.silent = true
    let quiet = chrome(.connected(silent)) { $0.mode = .controlling }
    #expect(quiet.canControl == live.canControl)
    #expect(quiet.chosen == live.chosen)
    #expect(!chrome(.reconnecting(.sample())) { $0.mode = .watching }.canControl)
    #expect(!chrome(.reconnecting(.sample(.watchOnly))) { $0.mode = .controlling }.canControl)
  }

  @Test("control comes back only to a picture that paused while controlling a Mac that allows it, and shows so")
  func controlReturns() {
    let returning = chrome(.reconnecting(.sample())) { $0.mode = .controlling }
    #expect(returning.controlReturns)
    #expect(returning.chosen == .controlling)
    #expect(returning.mode == .watching)
    #expect(!chrome(.reconnecting(.sample())) { $0.mode = .watching }.controlReturns)
    #expect(!chrome(.reconnecting(.sample(.watchOnly))) { $0.mode = .controlling }.controlReturns)
    #expect(!chrome(.reconnecting(.sample(drawn: false))) { $0.mode = .controlling }.controlReturns)
    var silent = Watching.sample()
    silent.silent = true
    #expect(chrome(.connected(silent)) { $0.mode = .controlling }.controlReturns)
    #expect(!chrome(.connected(silent)) { $0.mode = .watching }.controlReturns)
    let live = chrome(.connected(.sample())) { $0.mode = .controlling }
    #expect(!live.controlReturns)
    #expect(live.chosen == .controlling)
  }

  @Test(
    "a silent Mac's picture is paused, dimmed with Reconnecting in the header, and the chip shows once it has lasted"
  )
  func silent() {
    var silent = Watching.sample()
    silent.silent = true
    let paused = chrome(.connected(silent)) {
      $0.mode = .controlling
      $0.reconnectingShown = false
    }
    #expect(paused.dimmed)
    #expect(paused.status == ViewerWords.reconnectingState)
    #expect(paused.reconnecting == nil)
    #expect(paused.mode == .watching)
    #expect(chrome(.reconnecting(.sample())) { $0.reconnectingShown = false }.reconnecting == nil)
    #expect(chrome(.connected(silent)).reconnecting == ViewerWords.reconnecting)
    #expect(!chrome(.connected(.sample())).dimmed)
  }

  @Test("a reconnect and a silent Mac say the same, and more once they have lasted")
  func stillWaiting() {
    #expect(chrome(.reconnecting(.sample())).reconnectingDetail == ViewerWords.reconnectingDetail)
    let lasted = chrome(.reconnecting(.sample())) { $0.stillWaiting = true }
    #expect(lasted.reconnectingDetail == ViewerWords.stillTrying("work"))
    var silent = Watching.sample()
    silent.silent = true
    #expect(chrome(.connected(silent)).reconnectingDetail == ViewerWords.reconnectingDetail)
    #expect(chrome(.connected(silent)) { $0.stillWaiting = true }.reconnectingDetail == ViewerWords.stillTrying("work"))
  }

  @Test("an iPad's paused picture leaves out the line about typing, and says what to check once it has lasted")
  func pausedOnAnIPad() {
    let paused = chrome(.reconnecting(.sample()), here: .iPad)
    #expect(paused.reconnecting == ViewerWords.reconnecting)
    #expect(paused.reconnectingDetail == nil)
    let still = chrome(.reconnecting(.sample()), here: .iPad) { $0.stillWaiting = true }
    #expect(still.reconnectingDetail == ViewerWords.stillTrying("work"))
  }

  @Test("the stats card has the delay, frames, picture, data, round trip, each stage, quality and late frames")
  func stats() {
    var watched = Watching.sample()
    watched.stream = StreamStarted(generation: 1, display: 1, width: 1512, height: 982)
    let lines = ViewerPresenter.stats(watched)
    let labels = lines.map(\.label)
    let first = [ViewerWords.delay, ViewerWords.frames, ViewerWords.picture, ViewerWords.data, ViewerWords.roundTrip]
    #expect(Array(labels.prefix(5)) == first)
    #expect(lines.count == 11)
    #expect(lines[0].value == ViewerWords.none)
    #expect(lines[2].value == "1512 × 982")
  }
}
