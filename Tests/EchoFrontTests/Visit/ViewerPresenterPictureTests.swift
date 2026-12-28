import EchoLink
import EchoModel
import EchoTestSupport
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

@MainActor
struct ViewerPresenterPictureTests {
  @Test("a picture opens watching; controlling turns the dot blue")
  func picture() {
    let watched = ChromeFacts.chrome(.connected(.sample()))
    #expect(watched.hasPicture)
    #expect(watched.message == nil)
    #expect(watched.mode == .watching)
    #expect(watched.dot == .live)
    let controlling = ChromeFacts.chrome(.connected(.sample())) { $0.mode = .controlling }
    #expect(controlling.mode == .controlling)
    #expect(controlling.dot == .acting)
    #expect(controlling.status == ViewerWords.controlling)
  }

  @Test("without Accessibility there, the picture shows, Control is greyed out and a note says why")
  func watchOnly() {
    let state = ChromeFacts.chrome(.connected(.sample(.accessibilityOff))) { $0.mode = .controlling }
    #expect(state.hasPicture)
    #expect(!state.canControl)
    #expect(state.mode == .watching)
    #expect(state.note == ViewerWords.needsAccessibility("work"))
    #expect(ChromeFacts.chrome(.connected(.sample(.controlBack))).canControl)
  }

  @Test("Watch, Control and the control note name the shortcut chosen, Watch and Control only while it switches")
  func modeHelp() {
    let controllable = ChromeFacts.chrome(.connected(.sample(.controlBack))) {
      $0.keys = "⌃⌥C"
      $0.keysCapped = "⌃⌥ C"
    }
    #expect(controllable.watchHelp == ViewerWords.modeHelp(ViewerWords.watch, keys: "⌃⌥C"))
    #expect(controllable.controlHelp == ViewerWords.modeHelp(ViewerWords.control, keys: "⌃⌥C"))
    #expect(controllable.controlNote.keys == "⌃⌥ C")
    #expect(ChromeFacts.chrome(.connected(.sample(.watchOnly))).watchHelp == ViewerWords.watch)
  }

  @Test("the one button for watch and control hints the mode it switches to with the shortcut, and greyed says why")
  func modeHint() {
    let watched = ChromeFacts.chrome(.connected(.sample(.controlBack))) { $0.keys = "⌃⌥C" }
    #expect(watched.modeHint == ViewerWords.modeHint(to: ViewerWords.control, keys: "⌃⌥C"))
    let controlling = ChromeFacts.chrome(.connected(.sample(.controlBack))) {
      $0.mode = .controlling
      $0.keys = "⌃⌥C"
    }
    #expect(controlling.modeHint == ViewerWords.modeHint(to: ViewerWords.watch, keys: "⌃⌥C"))
    #expect(
      ChromeFacts.chrome(.connected(.sample(.accessibilityOff))).modeHint == ViewerWords.needsAccessibility("work")
    )
  }

  @Test("greyed Control explains itself with the note's words")
  func greyedControlHelp() {
    #expect(ChromeFacts.chrome(.connected(.sample(.watchOnly))).controlHelp == ViewerWords.watchOnly("work"))
    #expect(
      ChromeFacts.chrome(.connected(.sample(.accessibilityOff))).controlHelp == ViewerWords.needsAccessibility("work")
    )
    #expect(ChromeFacts.chrome(.reconnecting(.sample(.watchOnly))).controlHelp == ViewerWords.control)
  }

  @Test("a lock over a watch-only Mac keeps it watch only once unlocked")
  func lockedWatchOnly() {
    var watching = Watching.sample(.watchOnly)
    watching.note(.locked)
    watching.note(.unlocked)
    let state = ChromeFacts.chrome(.connected(watching)) { $0.mode = .controlling }
    #expect(!state.canControl)
    #expect(state.mode == .watching)
  }

  @Test("a locked Mac is a wait in orange")
  func locked() {
    let state = ChromeFacts.chrome(.connected(.sample(.locked)))
    #expect(!state.hasPicture)
    #expect(state.dot == .waiting)
    #expect(state.trailing == ViewerWords.disconnect)
    #expect(state.message?.title == ViewerWords.locked("work"))
    #expect(state.message?.badge == ViewerBadge(symbol: ViewerFigure.locked, tone: .waiting))
    #expect(state.message?.waiting == ViewerWords.waitingToUnlock("work"))
  }

  @Test("a locked Mac that doesn't allow this device to unlock it says so and where to allow it, or that it watches")
  func lockedSaysWhere() {
    let state = ChromeFacts.chrome(.connected(.sample(.locked)))
    #expect(state.message?.body == ViewerWords.notAllowedToUnlock("work", here: .mac))
    #expect(state.message?.help == ViewerWords.allowOn("work", here: .mac))
    #expect(state.message?.helpPath == ViewerWords.unlockPath("home iMac"))
    var watching = Watching.sample(.watchOnly)
    watching.note(.locked)
    let watches = ChromeFacts.chrome(.connected(watching))
    #expect(watches.message?.body == ViewerWords.watchOnlyLocked("work", here: .mac))
    #expect(watches.message?.help == nil)
  }

  @Test("a locked Mac whose Echo lacks Accessibility says so, and one being reconnected to blames no choice")
  func lockedWithoutAccessibilityOrWhileReconnecting() {
    var lacks = Watching.sample(.accessibilityOff)
    lacks.note(.locked)
    lacks.mayUnlock = true
    let state = ChromeFacts.chrome(.connected(lacks))
    #expect(state.message?.unlock == nil)
    #expect(state.message?.body == ViewerWords.unlockNeedsAccessibility("work", here: .mac))
    #expect(state.message?.help == nil)
    let reconnecting = ChromeFacts.chrome(.reconnecting(.sample(.locked)))
    #expect(reconnecting.message?.body == ViewerWords.unlockItThere("work"))
    #expect(reconnecting.message?.helpPath == nil)
  }

  @Test("a Mac that takes back control while locked takes back the password field with it")
  func controlTakenBackHidesField() {
    var watching = Watching.sample(.locked)
    watching.mayUnlock = true
    #expect(ChromeFacts.chrome(.connected(watching)).message?.unlock != nil)
    watching.control = .watchOnly
    #expect(ChromeFacts.chrome(.connected(watching)).message?.unlock == nil)
  }

  @Test("a locked Mac that lets this device unlock it asks for its password, and says so while it is tried and after")
  func lockedUnlockable() {
    var watching = Watching.sample(.locked)
    #expect(ChromeFacts.chrome(.connected(watching)).message?.unlock == nil)
    watching.mayUnlock = true
    let ready = ChromeFacts.chrome(.connected(watching))
    let entry = UnlockEntry(
      placeholder: ViewerWords.password,
      button: ViewerWords.unlock,
      footnote: ViewerWords.sentOnce("work")
    )
    #expect(ready.message?.unlock == entry)
    #expect(ready.message?.waiting == nil)
    let sending = ChromeFacts.chrome(.connected(watching)) { $0.unlockTry = .sending }
    #expect(sending.message?.unlock?.isSending == true)
    #expect(sending.message?.unlock?.placeholder == ViewerWords.unlocking("work"))
    #expect(sending.message?.unlock?.button == ViewerWords.unlock)
    #expect(sending.message?.unlock?.note == nil)
    let still = ChromeFacts.chrome(.connected(watching)) { $0.unlockTry = .stillLocked }
    #expect(still.message?.unlock?.note == ViewerWords.stillLocked)
    #expect(still.message?.unlock?.button == ViewerWords.unlock)
    let cant = ChromeFacts.chrome(.connected(watching)) { $0.unlockTry = .cantSend }
    #expect(cant.message?.unlock?.note == ViewerWords.cantType)
    var quiet = watching
    quiet.silent = true
    #expect(ChromeFacts.chrome(.connected(quiet)).message?.unlock?.isSending == true)
    watching.note(.unlocked)
    watching.note(.locked)
    #expect(ChromeFacts.chrome(.connected(watching)).message?.unlock == nil)
  }

  @Test("a closed lid says so over the lock and the stopped picture, with no password box or Try Again")
  func lidClosed() {
    var locked = Watching.sample(.locked)
    locked.mayUnlock = true
    locked.lidClosed = true
    var stopped = Watching.sample(.pictureFailed)
    stopped.lidClosed = true
    for watching in [locked, stopped] {
      let state = ChromeFacts.chrome(.connected(watching))
      #expect(state.status == ViewerWords.lidClosedState)
      #expect(state.message?.title == ViewerWords.lidClosed("work"))
      #expect(state.message?.badge == ViewerBadge(symbol: ViewerFigure.lidClosed, tone: .waiting))
      #expect(state.message?.unlock == nil)
      #expect(state.message?.action == nil)
    }
  }

  @Test("Screen Recording off there is a wait, in orange, with no button")
  func screenRecordingOff() {
    let state = ChromeFacts.chrome(.connected(.sample(.screenRecordingOff)))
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
    let state = ChromeFacts.chrome(.reconnecting(quitting))
    #expect(!state.hasPicture)
    #expect(state.reconnecting == nil)
    #expect(state.status == ViewerWords.reconnectingState)
    #expect(state.trailing == ViewerWords.disconnect)
    #expect(state.message?.title == ViewerWords.reopening("work"))
    #expect(state.message?.badge == ViewerBadge(symbol: ViewerFigure.reopening, tone: .waiting))
    #expect(state.message?.waiting == ViewerWords.reconnecting)
    let reopened = ViewerPresenter.shown(.connected(.sample(drawn: false)), paused: quitting)
    #expect(ChromeFacts.chrome(reopened).message?.title == ViewerWords.reopening("work"))
  }

  @Test("a picture that stopped there offers Try Again with a help line; one this Mac couldn't show draws this Mac")
  func pictureStopped() {
    let stopped = ChromeFacts.chrome(.connected(.sample(.pictureFailed))).message
    #expect(stopped?.title == ViewerWords.pictureStopped("work", here: .mac))
    #expect(stopped?.device == ChromeFacts.there)
    #expect(stopped?.action == ViewerAction(title: ViewerWords.tryAgain, event: .retryPicture, isDefault: true))
    #expect(stopped?.help == ViewerWords.pictureStoppedHelp("work", here: .mac))
    var failed = Watching.sample()
    failed.couldntDecode()
    let undecoded = ChromeFacts.chrome(.connected(failed)).message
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
    #expect(
      ChromeFacts.chrome(.connected(failed)) { $0.connectingShown = false }.message?.title
        == ViewerWords.connecting("work")
    )
    #expect(!ChromeFacts.chrome(.connected(failed)).hasPicture)
  }

  @Test("reconnecting keeps the paused picture, watching only, with the chip")
  func reconnecting() {
    let state = ChromeFacts.chrome(.reconnecting(.sample())) { $0.mode = .controlling }
    #expect(state.hasPicture)
    #expect(state.mode == .watching)
    #expect(state.reconnecting == ViewerWords.reconnecting)
  }

  @Test("a pause leaves Watch · Control as it was while control comes back, and Control waits for the picture else")
  func pauseKeepsTheChoice() {
    let live = ChromeFacts.chrome(.connected(.sample())) { $0.mode = .controlling }
    let returning = ChromeFacts.chrome(.reconnecting(.sample())) { $0.mode = .controlling }
    #expect(returning.canControl == live.canControl)
    #expect(returning.chosen == live.chosen)
    var silent = Watching.sample()
    silent.silent = true
    let quiet = ChromeFacts.chrome(.connected(silent)) { $0.mode = .controlling }
    #expect(quiet.canControl == live.canControl)
    #expect(quiet.chosen == live.chosen)
    #expect(!ChromeFacts.chrome(.reconnecting(.sample())) { $0.mode = .watching }.canControl)
    #expect(!ChromeFacts.chrome(.reconnecting(.sample(.watchOnly))) { $0.mode = .controlling }.canControl)
  }

  @Test("control comes back only to a picture that paused while controlling a Mac that allows it, and shows so")
  func controlReturns() {
    let returning = ChromeFacts.chrome(.reconnecting(.sample())) { $0.mode = .controlling }
    #expect(returning.controlReturns)
    #expect(returning.chosen == .controlling)
    #expect(returning.mode == .watching)
    #expect(!ChromeFacts.chrome(.reconnecting(.sample())) { $0.mode = .watching }.controlReturns)
    #expect(!ChromeFacts.chrome(.reconnecting(.sample(.watchOnly))) { $0.mode = .controlling }.controlReturns)
    #expect(!ChromeFacts.chrome(.reconnecting(.sample(drawn: false))) { $0.mode = .controlling }.controlReturns)
    var silent = Watching.sample()
    silent.silent = true
    #expect(ChromeFacts.chrome(.connected(silent)) { $0.mode = .controlling }.controlReturns)
    #expect(!ChromeFacts.chrome(.connected(silent)) { $0.mode = .watching }.controlReturns)
    let live = ChromeFacts.chrome(.connected(.sample())) { $0.mode = .controlling }
    #expect(!live.controlReturns)
    #expect(live.chosen == .controlling)
  }

  @Test(
    "a silent Mac's picture is paused, dimmed with Reconnecting in the header, and the chip shows once it has lasted"
  )
  func silent() {
    var silent = Watching.sample()
    silent.silent = true
    let paused = ChromeFacts.chrome(.connected(silent)) {
      $0.mode = .controlling
      $0.reconnectingShown = false
    }
    #expect(paused.dimmed)
    #expect(paused.status == ViewerWords.reconnectingState)
    #expect(paused.reconnecting == nil)
    #expect(paused.mode == .watching)
    #expect(ChromeFacts.chrome(.reconnecting(.sample())) { $0.reconnectingShown = false }.reconnecting == nil)
    #expect(ChromeFacts.chrome(.connected(silent)).reconnecting == ViewerWords.reconnecting)
    #expect(!ChromeFacts.chrome(.connected(.sample())).dimmed)
  }

  @Test("a reconnect and a silent Mac say the same, and more once they have lasted")
  func stillWaiting() {
    #expect(ChromeFacts.chrome(.reconnecting(.sample())).reconnectingDetail == ViewerWords.reconnectingDetail)
    let lasted = ChromeFacts.chrome(.reconnecting(.sample())) { $0.stillWaiting = true }
    #expect(lasted.reconnectingDetail == ViewerWords.stillTrying("work"))
    var silent = Watching.sample()
    silent.silent = true
    #expect(ChromeFacts.chrome(.connected(silent)).reconnectingDetail == ViewerWords.reconnectingDetail)
    #expect(
      ChromeFacts.chrome(.connected(silent)) { $0.stillWaiting = true }.reconnectingDetail
        == ViewerWords.stillTrying("work")
    )
  }

  @Test("an iPad's paused picture leaves out the line about typing, and says what to check once it has lasted")
  func pausedOnAnIPad() {
    let paused = ChromeFacts.chrome(.reconnecting(.sample()), here: .iPad)
    #expect(paused.reconnecting == ViewerWords.reconnecting)
    #expect(paused.reconnectingDetail == nil)
    let still = ChromeFacts.chrome(.reconnecting(.sample()), here: .iPad) { $0.stillWaiting = true }
    #expect(still.reconnectingDetail == ViewerWords.stillTrying("work"))
  }

  @Test("the stats Settings shows as a sample are the card's first lines, in its order and names")
  func sampleStats() {
    let sample = ViewerPresenter.sampleStats.map(\.label)
    let card = ViewerPresenter.stats(.sample())
    let first = card.prefix(sample.count)
    #expect(sample == first.map(\.label))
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
