import EchoLink
import EchoTestSupport
import EchoUI
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

@MainActor
struct ViewerPresenterTests {
  private let display = DisplayInfo(
    id: 1,
    name: "Built-in Retina Display",
    pixelWidth: 3024,
    pixelHeight: 1964,
    pointWidth: 1512,
    pointHeight: 982
  )

  // The Macs drawn: "work" is a laptop by its name, and this Mac, "home iMac", a display.
  private let there = "laptopcomputer"
  private let here = MacIcon.iMac.symbol

  private func watching(_ notice: Notice? = nil, display: Bool = true, drawn: Bool = true) -> Watching {
    var watching = Watching(name: "work")
    watching.display = display ? self.display : nil
    watching.pictureShown = display && drawn
    if let notice {
      watching.note(notice)
    }
    return watching
  }

  private func chrome(
    _ phase: ViewerPhase,
    mode: ViewerMode = .watching,
    shown: Bool = true,
    chip: Bool = true,
    still: Bool = false,
    note: String? = nil,
    pairAgainFailed: String? = nil,
    routed: Bool = false,
    keys: String = "⌘Esc",
    keysCapped: String = "⌘ Esc",
    here: Here = .mac
  ) -> ViewerChromeState {
    var macs = VisitMacs.plain("work", thisMac: "home iMac")
    macs.here = here
    return ViewerPresenter.chrome(
      macs: macs,
      phase: phase,
      mode: mode,
      scale: .fit,
      showsStats: false,
      connectingShown: shown,
      reconnectingShown: chip,
      stillWaiting: still,
      passingNote: note,
      pairAgainFailed: pairAgainFailed,
      routed: routed,
      keys: keys,
      keysCapped: keysCapped
    )
  }

  @Test("the picture is named for VoiceOver by its Mac, and the menu the controls fold into as the menu bar's is")
  func names() {
    let shown = chrome(.connected(watching()))
    #expect(shown.screenLabel == ViewerWords.screen(of: shown.name))
    #expect(shown.controlsMenu == MenuBarWords.view)
  }

  @Test("connecting is orange, offers Cancel under its words, and after its patience says it is still connecting")
  func connecting() {
    #expect(chrome(.connecting, shown: false).message == nil)
    let shown = chrome(.connecting)
    #expect(shown.message?.title == ViewerWords.connecting("work"))
    #expect(shown.message?.isBusy == true)
    #expect(shown.message?.secondary == ViewerAction(title: ViewerWords.cancel, event: .leave))
    #expect(shown.dot == .waiting)
    #expect(shown.trailing == nil)
    #expect(!shown.hasPicture)
    let still = chrome(.connecting, still: true).message
    #expect(still?.title == ViewerWords.stillConnecting("work"))
    #expect(still?.body == ViewerWords.awakeAndOnline("work"))
    let firstFrame = chrome(.connected(watching(drawn: false)), still: true)
    #expect(firstFrame.message?.title == ViewerWords.stillConnecting("work"))
    #expect(firstFrame.dot == .waiting)
  }

  @Test("once the Mac let this one in, Disconnect in the header is the way out while its picture is still to come")
  func disconnectWhileInWithoutPicture() {
    let paused = ViewerPresenter.shown(.connected(watching(display: false)), paused: watching(display: false))
    for phase in [.connected(watching(display: false)), paused] {
      let state = chrome(phase)
      #expect(!state.hasPicture)
      #expect(state.trailing == ViewerWords.disconnect)
      #expect(state.message?.isBusy == true)
      #expect(state.message?.secondary == nil)
    }
  }

  @Test("the code check shows the code grouped, under This Mac shows, with They Don't Match beside They Match")
  func compare() {
    let state = chrome(.waiting(SampleCode.code, matched: false))
    let message = state.message
    #expect(message?.device == nil)
    #expect(message?.code == "599 397")
    #expect(message?.codeLabel == ViewerWords.thisDeviceShows(.mac))
    #expect(message?.secondary == ViewerAction(title: ViewerWords.theyDontMatch, event: .codesDiffer))
    #expect(message?.action == ViewerAction(title: ViewerWords.codesMatch, event: .codesMatch, isDefault: true))
    #expect(state.dot == .waiting)
    #expect(state.trailing == ViewerWords.cancel)
  }

  @Test("pairing names the other Mac as it names itself, while the header keeps the name chosen here")
  func pairingNamesTheMacsOwn() {
    var macs = VisitMacs.plain("work", thisMac: "home iMac")
    macs.name = "Desk"
    let state = ViewerPresenter.chrome(
      macs: macs,
      phase: .waiting(SampleCode.code, matched: false),
      mode: .watching,
      scale: .fit,
      showsStats: false,
      connectingShown: true,
      reconnectingShown: true,
      stillWaiting: false,
      passingNote: nil,
      pairAgainFailed: nil,
      routed: false,
      keys: "⌘Esc",
      keysCapped: "⌘ Esc"
    )
    #expect(state.name == "Desk")
    #expect(state.message?.title == ViewerWords.checkCode("work"))
  }

  @Test("once the codes match the window waits for Allow with the code on its waiting line")
  func matched() {
    let message = chrome(.waiting(SampleCode.code, matched: true)).message
    #expect(message?.title == ViewerWords.waitingTitle("work"))
    #expect(message?.device == there)
    #expect(message?.badge == ViewerBadge(symbol: ViewerFigure.matched, tone: .waiting))
    #expect(message?.waiting == ViewerWords.codeMatched("599 397"))
    #expect(message?.action == nil)
    #expect(message?.secondary == nil)
  }

  @Test("an ended visit has no toolbar button, and Esc closes it")
  func endedHasNoButton() {
    let endings: [ViewerEnding] = [
      .cantReach(afterDrop: false), .cantReach(afterDrop: true), .tailscaleOff, .notApproved, .lostPairing, .stopped,
      .otherKey, .otherVersion(newer: true), .otherVersion(newer: false), .cantDraw, .codesDiffer,
    ]
    for ending in endings {
      let state = chrome(.ended(ending))
      #expect(state.trailing == nil)
      #expect(state.message?.escape == .close)
      #expect(state.message?.waiting == nil)
    }
    #expect(chrome(.connecting).message?.escape == nil)
    #expect(chrome(.waiting(SampleCode.code, matched: false)).message?.escape == nil)
  }

  @Test("every ending has a next step, drawn in the accent and pressed by Return, also where it has one button")
  func endingHasNextStep() {
    let endings: [ViewerEnding] = [
      .cantReach(afterDrop: false), .cantReach(afterDrop: true), .tailscaleOff, .notApproved, .lostPairing, .stopped,
      .otherKey, .otherVersion(newer: true), .otherVersion(newer: false), .cantDraw, .codesDiffer,
    ]
    for here in [Here.mac, .iPad] {
      for ending in endings {
        #expect(chrome(.ended(ending), here: here).message?.action?.isDefault == true, "\(ending) on \(here)")
      }
    }
  }

  @Test("the other Mac ending the visit offers Open Again, with Close")
  func stopped() {
    let state = chrome(.ended(.stopped))
    #expect(state.status == ViewerWords.stoppedState)
    #expect(state.dot == .resting)
    let message = state.message
    #expect(message?.title == ViewerWords.stopped("work"))
    #expect(message?.device == there)
    #expect(message?.badge == ViewerBadge(symbol: ViewerFigure.stopped, tone: .ended))
    #expect(message?.secondary == ViewerAction(title: ViewerWords.close, event: .close))
    #expect(message?.action == ViewerAction(title: ViewerWords.openAgain, event: .again, isDefault: true))
  }

  @Test("a Mac never reached offers Try Again; one lost after two minutes of tries says the connection was lost")
  func cantReach() {
    let never = chrome(.ended(.cantReach(afterDrop: false)))
    #expect(never.status == ViewerWords.cantReachState)
    #expect(never.message?.title == ViewerWords.cantReach("work"))
    #expect(never.message?.badge == ViewerBadge(symbol: ViewerFigure.noSignal, tone: .ended))
    #expect(never.message?.action == ViewerAction(title: ViewerWords.tryAgain, event: .again, isDefault: true))
    let lost = chrome(.ended(.cantReach(afterDrop: true)))
    #expect(lost.status == ViewerWords.lostState)
    #expect(lost.message?.title == ViewerWords.lost("work"))
    #expect(lost.message?.body == ViewerWords.lostBody("work"))
    #expect(lost.message?.action == never.message?.action)
  }

  @Test("a dial that found nobody names Tailscale when the Mac has a route")
  func cantReachRouted() {
    let never = chrome(.ended(.cantReach(afterDrop: false)))
    #expect(never.message?.body == ViewerWords.cantReachBody("work"))
    let routed = chrome(.ended(.cantReach(afterDrop: false)), routed: true)
    #expect(routed.message?.title == never.message?.title)
    #expect(routed.message?.body == ViewerWords.cantReachRoutedBody("work"))
    #expect(chrome(.ended(.cantReach(afterDrop: true)), routed: true).message?.body == ViewerWords.lostBody("work"))
  }

  @Test("Tailscale off here says so, and when turning it on helps")
  func tailscaleOff() {
    let never = chrome(.ended(.cantReach(afterDrop: false)), routed: true)
    let off = chrome(.ended(.tailscaleOff), routed: true)
    #expect(off.status == never.status)
    #expect(off.message?.title == never.message?.title)
    #expect(off.message?.badge == never.message?.badge)
    #expect(off.message?.body == ViewerWords.tailscaleOffBody("work"))
    #expect(off.message?.action == never.message?.action)
  }

  @Test("a Mac that didn't allow this one offers Ask Again as the default")
  func notAllowed() {
    let state = chrome(.ended(.notApproved))
    #expect(state.status == ViewerWords.notAllowedState)
    #expect(state.message?.title == ViewerWords.notAllowed("work", here: .mac))
    #expect(state.message?.action == ViewerAction(title: ViewerWords.askAgain, event: .again, isDefault: true))
    #expect(state.message?.secondary?.event == .close)
  }

  @Test("a lost pairing names this Mac to forget there, with the path as a help line")
  func lostPairing() {
    let message = chrome(.ended(.lostPairing)).message
    #expect(message?.body == ViewerWords.lostPairingBody("work", "home iMac", here: .mac))
    #expect(message?.help == ViewerWords.onMac("work"))
    #expect(message?.helpPath == ViewerWords.forgetPath("home iMac"))
    #expect(message?.action == ViewerAction(title: ViewerWords.tryAgain, event: .again, isDefault: true))
  }

  @Test("a Mac with another key cautions in orange, and Close, not Pair Again…, is the default")
  func otherKey() {
    let state = chrome(.ended(.otherKey))
    #expect(state.dot == .waiting)
    let message = state.message
    #expect(message?.badge == ViewerBadge(symbol: ViewerFigure.caution, tone: .waiting))
    #expect(message?.secondary == ViewerAction(title: ViewerWords.pairAgain, event: .pairAgain))
    #expect(message?.action == ViewerAction(title: ViewerWords.close, event: .close, isDefault: true))
    #expect(message?.help == nil)
    let failed = chrome(.ended(.otherKey), pairAgainFailed: LinkError.pairedMacsUnsaved.description)
    #expect(failed.message?.help == LinkError.pairedMacsUnsaved.description)
  }

  @Test("a newer Echo there draws this Mac and offers the download; an older one draws that Mac and offers Try Again")
  func otherVersion() {
    let newer = chrome(.ended(.otherVersion(newer: true)))
    #expect(newer.status == ViewerWords.needsUpdateState)
    #expect(newer.message?.title == ViewerWords.newerThere("work"))
    #expect(newer.message?.device == here)
    #expect(
      newer.message?.action == ViewerAction(title: ViewerWords.downloadUpdate, event: .download, isDefault: true)
    )
    let older = chrome(.ended(.otherVersion(newer: false)))
    #expect(older.status == ViewerWords.otherVersionState)
    #expect(older.message?.title == ViewerWords.olderThere("work"))
    #expect(older.message?.device == there)
    #expect(older.message?.action == ViewerAction(title: ViewerWords.tryAgain, event: .again, isDefault: true))
  }

  @Test("on an iPad, each sentence that names this device names this iPad, and a newer Echo there offers Close alone")
  func onAnIPad() {
    let code = chrome(.waiting(SampleCode.code, matched: false), here: .iPad).message
    #expect(code?.codeLabel == ViewerWords.thisDeviceShows(.iPad))
    #expect(code?.body == ViewerWords.checkCodeBody("work", here: .iPad))
    #expect(chrome(.ended(.notApproved), here: .iPad).message?.title == ViewerWords.notAllowed("work", here: .iPad))
    let lost = chrome(.ended(.lostPairing), here: .iPad).message
    #expect(lost?.body == ViewerWords.lostPairingBody("work", "home iMac", here: .iPad))
    let newer = chrome(.ended(.otherVersion(newer: true)), here: .iPad).message
    #expect(newer?.body == ViewerWords.newerThereBody("work", here: .iPad))
    #expect(newer?.action == ViewerAction(title: ViewerWords.close, event: .close, isDefault: true))
    #expect(newer?.secondary == nil)
    let older = chrome(.ended(.otherVersion(newer: false)), here: .iPad).message
    #expect(older?.body == ViewerWords.olderThereBody("work", here: .iPad))
    #expect(chrome(.ended(.cantDraw), here: .iPad).message?.title == ViewerWords.cantDrawTitle(.iPad))
    #expect(chrome(.ended(.codesDiffer), here: .iPad).message?.body == ViewerWords.codesDifferBody("work", here: .iPad))
    var failed = watching()
    failed.couldntDecode()
    let undecoded = chrome(.connected(failed), here: .iPad).message
    #expect(undecoded?.title == ViewerWords.cantDecode("work", here: .iPad))
    #expect(undecoded?.help == ViewerWords.cantDecodeHelp(.iPad))
    let differs = { (words: (Here) -> String) in words(.mac) != words(.iPad) }
    #expect(differs(ViewerWords.thisDeviceShows))
    #expect(differs { ViewerWords.checkCodeBody("work", here: $0) })
    #expect(differs { ViewerWords.notAllowed("work", here: $0) })
    #expect(differs { ViewerWords.lostPairingBody("work", "home iMac", here: $0) })
    #expect(differs { ViewerWords.newerThereBody("work", here: $0) })
    #expect(differs { ViewerWords.olderThereBody("work", here: $0) })
    #expect(differs(ViewerWords.cantDrawTitle))
    #expect(differs { ViewerWords.codesDifferBody("work", here: $0) })
    #expect(differs { ViewerWords.cantDecode("work", here: $0) })
    #expect(differs(ViewerWords.cantDecodeHelp))
  }

  @Test("a Mac this one can't draw offers Close only")
  func cantDraw() {
    let message = chrome(.ended(.cantDraw)).message
    #expect(message?.title == ViewerWords.cantDrawTitle(.mac))
    #expect(message?.device == here)
    #expect(message?.secondary == nil)
    #expect(message?.action == ViewerAction(title: ViewerWords.close, event: .close, isDefault: true))
  }

  @Test("codes that didn't match say nothing was shared, with Close as the default")
  func codesDiffer() {
    let state = chrome(.ended(.codesDiffer))
    #expect(state.status == ViewerWords.codesDifferState)
    #expect(state.message?.title == ViewerWords.nothingShared)
    #expect(state.message?.badge == ViewerBadge(symbol: ViewerFigure.differ, tone: .ended))
    #expect(state.message?.secondary == ViewerAction(title: ViewerWords.tryAgain, event: .again))
    #expect(state.message?.action == ViewerAction(title: ViewerWords.close, event: .close, isDefault: true))
  }

  @Test("a declined Mac is not allowed; a lost pairing is its own ending; the rest can't reach it")
  func ending() {
    #expect(ViewerEnding(.forgotten("work")) == .lostPairing)
    #expect(ViewerEnding(.declined("work")) == .notApproved)
    #expect(ViewerEnding(.refused("work")) == .notApproved)
    #expect(ViewerEnding(.otherVersion(newer: true)) == .otherVersion(newer: true))
    #expect(ViewerEnding(.otherVersion(newer: false)) == .otherVersion(newer: false))
    #expect(ViewerEnding(.unreachable("work")) == .cantReach(afterDrop: false))
    #expect(ViewerEnding(.closed) == .cantReach(afterDrop: false))
  }

  @Test("a picture opens watching; controlling turns the dot blue")
  func picture() {
    let watched = chrome(.connected(watching()))
    #expect(watched.hasPicture)
    #expect(watched.message == nil)
    #expect(watched.mode == .watching)
    #expect(watched.dot == .live)
    let controlling = chrome(.connected(watching()), mode: .controlling)
    #expect(controlling.mode == .controlling)
    #expect(controlling.dot == .acting)
    #expect(controlling.status == ViewerWords.controlling)
  }

  @Test("without Accessibility there, the picture shows, Control is greyed out and a note says why")
  func watchOnly() {
    let state = chrome(.connected(watching(.accessibilityOff)), mode: .controlling)
    #expect(state.hasPicture)
    #expect(!state.canControl)
    #expect(state.mode == .watching)
    #expect(state.note == ViewerWords.needsAccessibility("work"))
    #expect(chrome(.connected(watching(.controlBack))).canControl)
  }

  @Test("Watch, Control and the control note name the shortcut chosen, Watch and Control only while it switches")
  func modeHelp() {
    let controllable = chrome(.connected(watching(.controlBack)), keys: "⌃⌥C", keysCapped: "⌃⌥ C")
    #expect(controllable.watchHelp == ViewerWords.modeHelp(ViewerWords.watch, keys: "⌃⌥C"))
    #expect(controllable.controlHelp == ViewerWords.modeHelp(ViewerWords.control, keys: "⌃⌥C"))
    #expect(controllable.controlNote.keys == "⌃⌥ C")
    #expect(chrome(.connected(watching(.watchOnly))).watchHelp == ViewerWords.watch)
  }

  @Test("greyed Control explains itself with the note's words")
  func greyedControlHelp() {
    #expect(chrome(.connected(watching(.watchOnly))).controlHelp == ViewerWords.watchOnly("work"))
    #expect(chrome(.connected(watching(.accessibilityOff))).controlHelp == ViewerWords.needsAccessibility("work"))
    #expect(chrome(.reconnecting(watching(.watchOnly))).controlHelp == ViewerWords.control)
  }

  @Test("a lock over a watch-only Mac keeps it watch only once unlocked")
  func lockedWatchOnly() {
    var watching = watching(.watchOnly)
    watching.note(.locked)
    watching.note(.unlocked)
    let state = chrome(.connected(watching), mode: .controlling)
    #expect(!state.canControl)
    #expect(state.mode == .watching)
  }

  @Test("a locked Mac is a wait in orange")
  func locked() {
    let state = chrome(.connected(watching(.locked)))
    #expect(!state.hasPicture)
    #expect(state.dot == .waiting)
    #expect(state.trailing == ViewerWords.disconnect)
    #expect(state.message?.title == ViewerWords.locked("work"))
    #expect(state.message?.badge == ViewerBadge(symbol: ViewerFigure.locked, tone: .waiting))
    #expect(state.message?.waiting == ViewerWords.waitingToUnlock("work"))
  }

  @Test("Screen Recording off there is a wait, in orange, with no button")
  func screenRecordingOff() {
    let state = chrome(.connected(watching(.screenRecordingOff)))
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
    var quitting = watching(.screenRecordingOff, drawn: false)
    quitting.note(.ended)
    let state = chrome(.reconnecting(quitting))
    #expect(!state.hasPicture)
    #expect(state.reconnecting == nil)
    #expect(state.status == ViewerWords.reconnectingState)
    #expect(state.trailing == ViewerWords.disconnect)
    #expect(state.message?.title == ViewerWords.reopening("work"))
    #expect(state.message?.badge == ViewerBadge(symbol: ViewerFigure.reopening, tone: .waiting))
    #expect(state.message?.waiting == ViewerWords.reconnecting)
    let reopened = ViewerPresenter.shown(.connected(watching(drawn: false)), paused: quitting)
    #expect(chrome(reopened).message?.title == ViewerWords.reopening("work"))
  }

  @Test("a picture that stopped there offers Try Again with a help line; one this Mac couldn't show draws this Mac")
  func pictureStopped() {
    let stopped = chrome(.connected(watching(.pictureFailed))).message
    #expect(stopped?.title == ViewerWords.pictureStopped("work"))
    #expect(stopped?.device == there)
    #expect(stopped?.action == ViewerAction(title: ViewerWords.tryAgain, event: .retryPicture, isDefault: true))
    #expect(stopped?.help == ViewerWords.pictureStoppedHelp("work"))
    var failed = watching()
    failed.couldntDecode()
    let undecoded = chrome(.connected(failed)).message
    #expect(undecoded?.title == ViewerWords.cantDecode("work", here: .mac))
    #expect(undecoded?.device == here)
    #expect(undecoded?.action?.event == .retryPicture)
    #expect(undecoded?.help == ViewerWords.cantDecodeHelp(.mac))
  }

  @Test("asking for the picture again shows it coming, at once")
  func retryShowsConnecting() {
    var failed = watching()
    failed.couldntDecode()
    failed.retry()
    #expect(chrome(.connected(failed), shown: false).message?.title == ViewerWords.connecting("work"))
    #expect(!chrome(.connected(failed)).hasPicture)
  }

  @Test("reconnecting keeps the paused picture, watching only, with the chip")
  func reconnecting() {
    let state = chrome(.reconnecting(watching()), mode: .controlling)
    #expect(state.hasPicture)
    #expect(state.mode == .watching)
    #expect(!state.canControl)
    #expect(state.reconnecting == ViewerWords.reconnecting)
  }

  @Test("control comes back only to a picture that paused while controlling a Mac that allows it, and shows so")
  func controlReturns() {
    let returning = chrome(.reconnecting(watching()), mode: .controlling)
    #expect(returning.controlReturns)
    #expect(returning.chosen == .controlling)
    #expect(returning.mode == .watching)
    #expect(!chrome(.reconnecting(watching()), mode: .watching).controlReturns)
    #expect(!chrome(.reconnecting(watching(.watchOnly)), mode: .controlling).controlReturns)
    #expect(!chrome(.reconnecting(watching(drawn: false)), mode: .controlling).controlReturns)
    var silent = watching()
    silent.silent = true
    #expect(chrome(.connected(silent), mode: .controlling).controlReturns)
    #expect(!chrome(.connected(silent), mode: .watching).controlReturns)
    let live = chrome(.connected(watching()), mode: .controlling)
    #expect(!live.controlReturns)
    #expect(live.chosen == .controlling)
  }

  @Test(
    "a silent Mac's picture is paused, dimmed with Reconnecting in the header, and the chip shows once it has lasted"
  )
  func silent() {
    var silent = watching()
    silent.silent = true
    let paused = chrome(.connected(silent), mode: .controlling, chip: false)
    #expect(paused.dimmed)
    #expect(paused.status == ViewerWords.reconnectingState)
    #expect(paused.reconnecting == nil)
    #expect(paused.mode == .watching)
    #expect(!paused.canControl)
    #expect(chrome(.reconnecting(watching()), chip: false).reconnecting == nil)
    #expect(chrome(.connected(silent)).reconnecting == ViewerWords.reconnecting)
    #expect(!chrome(.connected(watching())).dimmed)
  }

  @Test("a reconnect and a silent Mac say the same, and more once they have lasted")
  func stillWaiting() {
    #expect(chrome(.reconnecting(watching())).reconnectingDetail == ViewerWords.reconnectingDetail)
    #expect(chrome(.reconnecting(watching()), still: true).reconnectingDetail == ViewerWords.stillTrying("work"))
    var silent = watching()
    silent.silent = true
    #expect(chrome(.connected(silent)).reconnectingDetail == ViewerWords.reconnectingDetail)
    #expect(chrome(.connected(silent), still: true).reconnectingDetail == ViewerWords.stillTrying("work"))
  }

  @Test("an iPad's paused picture leaves out the line about typing, and says what to check once it has lasted")
  func pausedOnAnIPad() {
    let paused = chrome(.reconnecting(watching()), here: .iPad)
    #expect(paused.reconnecting == ViewerWords.reconnecting)
    #expect(paused.reconnectingDetail == nil)
    let still = chrome(.reconnecting(watching()), still: true, here: .iPad)
    #expect(still.reconnectingDetail == ViewerWords.stillTrying("work"))
  }

  @Test("the stats card has the delay, frames, picture, data, round trip, each stage, quality and late frames")
  func stats() {
    var watched = watching()
    watched.stream = StreamStarted(generation: 1, display: 1, width: 1512, height: 982)
    let lines = ViewerPresenter.stats(watched)
    let labels = lines.map(\.label)
    let first = [ViewerWords.delay, ViewerWords.frames, ViewerWords.picture, ViewerWords.data, ViewerWords.roundTrip]
    #expect(Array(labels.prefix(5)) == first)
    #expect(lines.count == 11)
    #expect(lines[0].value == ViewerWords.none)
    #expect(lines[2].value == "1512 × 982")
  }

  @Test("until the first frame is drawn the page stays, or Connecting shows once connecting has taken a moment")
  func heldUntilDrawn() {
    let quick = chrome(.connected(watching(drawn: false)), shown: false)
    #expect(!quick.hasPicture)
    #expect(quick.message == nil)
    let slow = chrome(.connected(watching(drawn: false)), shown: true)
    #expect(!slow.hasPicture)
    #expect(slow.message?.title == ViewerWords.connecting("work"))
    #expect(chrome(.connected(watching())).hasPicture)
  }

  @Test("until a reconnect draws, the paused picture shows under Reconnecting, unless the new picture can't come")
  func shownWhileReconnecting() {
    let paused = watching()
    let fresh = watching(drawn: false)
    #expect(ViewerPresenter.shown(.connected(fresh), paused: paused) == .reconnecting(paused))
    #expect(ViewerPresenter.shown(.connected(fresh), paused: nil) == .connected(fresh))
    #expect(ViewerPresenter.shown(.connected(watching()), paused: paused) == .connected(watching()))
    var broken = fresh
    broken.couldntDecode()
    #expect(ViewerPresenter.shown(.connected(broken), paused: paused) == .connected(broken))
    let stopped = watching(.pictureFailed, drawn: false)
    #expect(ViewerPresenter.shown(.connected(stopped), paused: paused) == .connected(stopped))
  }

  @Test("the display menu shows only for a Mac with more than one display, with the shown one picked")
  func displayMenu() throws {
    var one = watching()
    one.displays = [display]
    #expect(chrome(.connected(one)).displays.isEmpty)
    let studio = DisplayInfo(
      id: 2,
      name: "Studio",
      pixelWidth: 5120,
      pixelHeight: 2880,
      pointWidth: 2560,
      pointHeight: 1440
    )
    var two = watching()
    two.displays = [display, studio]
    two.display = studio
    let state = chrome(.connected(two))
    #expect(state.displays == ["Built-in Retina Display", "Studio"])
    #expect(state.shownDisplayName == "Studio")
    var unnamed = two
    unnamed.displays[1].name = ""
    #expect(chrome(.connected(unnamed)).displays == ["Built-in Retina Display", ViewerWords.display(2)])
  }
}
