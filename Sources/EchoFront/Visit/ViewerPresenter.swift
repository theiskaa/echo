import EchoLink
import EchoUI
import EchoViewer
import EchoWire
import Foundation

/// What a visit shows on the main window's card and in its header, from where the visit has got to.
package enum ViewerPresenter {
  /// The chrome.
  ///
  /// - Parameters:
  ///   - macs: The two Macs' names and icons, and the device this is; this device's name is for a fix the person at the
  ///     other Mac makes.
  ///   - phase: Where the visit has got to.
  ///   - mode: Watching or controlling, as the person chose; while the picture is paused, what comes back with it.
  ///   - scale: Fit or 100%.
  ///   - showsStats: Whether the stats show.
  ///   - connectingShown: Whether connecting has lasted long enough to show.
  ///   - reconnectingShown: Whether a paused picture has been paused long enough to say Reconnecting over it.
  ///   - stillWaiting: Whether the wait shown has lasted long enough to say what to check.
  ///   - passingNote: A note shown for a few seconds, if any.
  ///   - pairAgainFailed: Why Pair Again… couldn't forget the Mac at that address, if it couldn't.
  ///   - routed: Whether the other Mac has a route into the tailnet stored, so a dial that found nobody was also tried
  ///     there.
  ///   - typed: Whether the person typed the name or address, and no paired Mac is known there, so a dial that found
  ///     nobody asks them to check it.
  ///   - code: The code the visit began with, scanned off the Mac's screen, if it did: its endings say to scan again
  ///     where asking again with it can't help.
  ///   - keys: The shortcut that takes control and gives it back, as a menu or help writes it: "⌘Esc".
  ///   - keysCapped: The same shortcut as a key cap writes it: "⌘ Esc".
  ///   - canDownload: Whether the newer Echo a Mac asks for can be got here, so its message offers the download.
  ///   - saving: What the device saves while it shows the Mac, where it saves; a Mac gives none, and shows nothing of
  ///     it.
  ///   - carried: What the visit's links have carried, which the stats card shows where the device saves.
  /// - Returns: What the window draws around and over the picture.
  package static func chrome(
    macs: VisitMacs,
    phase: VisitPhase,
    mode: ViewerMode,
    scale: ViewerScale,
    showsStats: Bool,
    connectingShown: Bool,
    reconnectingShown: Bool,
    stillWaiting: Bool,
    passingNote: String?,
    pairAgainFailed: String?,
    routed: Bool,
    typed: Bool = false,
    code: ScannedCode? = nil,
    keys: String,
    keysCapped: String,
    canDownload: Bool = false,
    saving: SavingShown? = nil,
    carried: DataCount = .zero
  ) -> ViewerChromeState {
    // The name as the sentences below hold it; the header shows it as it is.
    let name = macs.name.inSentence
    var state = ViewerChromeState(
      name: macs.name,
      status: "",
      screenLabel: ViewerWords.screen(of: macs.name),
      dot: .resting,
      hasPicture: false,
      mode: .watching,
      canControl: false,
      watch: ViewerWords.watch,
      control: ViewerWords.control,
      stats: ViewerWords.stats,
      fit: ViewerWords.fit,
      actual: ViewerWords.actual,
      scale: scale,
      modeLabel: ViewerWords.modeLabel,
      watchHelp: ViewerWords.watch,
      controlHelp: ViewerWords.control,
      scaleLabel: ViewerWords.scaleLabel,
      controlsMenu: MenuBarWords.view,
      fullScreen: ViewerWords.fullScreen,
      fullScreenSymbol: enterSymbol,
      displays: [],
      shownDisplayName: nil,
      showsStats: showsStats,
      trailing: ViewerWords.disconnect,
      message: nil,
      reconnecting: nil,
      reconnectingDetail: nil,
      note: nil,
      controlNote: ControlNote(
        lead: ViewerWords.controlNote(name),
        keys: keysCapped,
        tail: ViewerWords.givesBack
      ),
      statsLines: []
    )
    let figures = (other: macs.icon.symbol, here: macs.thisDeviceIcon.symbol)
    switch phase {
    case .connecting:
      // Cancel is under the words once connecting shows; until then the Mac's page stays, with nothing to cancel.
      state.status = ViewerWords.connectingState
      state.dot = .waiting
      state.trailing = nil
      state.message = connectingShown ? connecting(name, still: stillWaiting, cancel: true) : nil
    case .waiting(let code, let matched):
      state.status = ViewerWords.waitingState
      state.dot = .waiting
      state.trailing = ViewerWords.cancel
      // Pairing names the other Mac as it names itself, as its own screen does.
      state.message =
        if let code, !matched {
          compare(macs.ownName, code: code, here: macs.here)
        } else {
          allowThere(macs.ownName, device: figures.other, code: code)
        }
    case .connected(let watching):
      picture(
        &state,
        watching,
        name: name,
        here: macs.here,
        macs: figures,
        mode: mode,
        passingNote: passingNote,
        connectingShown: connectingShown,
        stillWaiting: stillWaiting,
        saving: saving,
        carried: carried
      )
      // Silent: paused as while reconnecting, as a standby link may take over at any moment.
      if watching.silent {
        pause(
          &state,
          name: name,
          here: macs.here,
          chosen: mode,
          reconnectingShown: reconnectingShown,
          stillWaiting: stillWaiting
        )
      }
    case .reconnecting(let watching) where ReconnectRule.reopens(watching):
      // It was showing why there was no picture, so there is none to pause: the window says what is happening.
      state.status = ViewerWords.reconnectingState
      state.dot = .waiting
      state.message = ViewerMessage(
        device: figures.other,
        badge: orange(ViewerFigure.reopening),
        title: ViewerWords.reopening(name),
        body: ViewerWords.reopeningBody,
        waiting: ViewerWords.reconnecting
      )
    case .reconnecting(let watching):
      picture(
        &state,
        watching,
        name: name,
        here: macs.here,
        macs: figures,
        mode: .watching,
        passingNote: nil,
        connectingShown: connectingShown,
        stillWaiting: false,
        saving: saving,
        carried: carried
      )
      pause(
        &state,
        name: name,
        here: macs.here,
        chosen: mode,
        reconnectingShown: reconnectingShown,
        stillWaiting: stillWaiting
      )
    case .ended(let ending):
      // The message has its own Close, which Esc presses.
      state.trailing = nil
      state.message = ended(
        ending,
        name: name,
        thisDevice: macs.thisDevice.inSentence,
        here: macs.here,
        macs: figures,
        pairAgainFailed: pairAgainFailed,
        routed: routed,
        typed: typed,
        code: code,
        canDownload: canDownload,
        &state
      )
      state.message?.escape = .close
    }
    // The shortcut is named only while it does something; greyed out, Control says why, as the note does.
    if state.canControl {
      state.watchHelp = ViewerWords.modeHelp(state.watch, keys: keys)
      state.controlHelp = ViewerWords.modeHelp(state.control, keys: keys)
      state.modeHint = ViewerWords.modeHint(to: state.chosen == .watching ? state.control : state.watch, keys: keys)
    } else if let note = state.note {
      state.controlHelp = note
      state.modeHint = note
    }
    return state
  }

  // A picture that isn't live: dimmed, Reconnecting in the header, and nothing typed is sent, control coming back with
  // the next picture if it was on; the chip says so over it once the pause has lasted, so a short one shows little.
  // Only a Mac says that nothing typed is sent: an iPad sends none.
  private static func pause(
    _ state: inout ViewerChromeState,
    name: String,
    here: Here,
    chosen: ViewerMode,
    reconnectingShown: Bool,
    stillWaiting: Bool
  ) {
    state.controlReturns = state.canControl && chosen == .controlling
    state.status = ViewerWords.reconnectingState
    state.dot = .waiting
    state.canControl = false
    state.mode = .watching
    state.note = nil
    state.dimmed = true
    guard reconnectingShown else {
      return
    }
    state.reconnecting = ViewerWords.reconnecting
    if stillWaiting {
      state.reconnectingDetail = ViewerWords.stillTrying(name)
    } else if !here.isTapped {
      state.reconnectingDetail = ViewerWords.reconnectingDetail
    }
  }

  /// The full-screen button as the window stands: into full screen, or out of it. The window knows whether it is, so it
  /// sets this on the chrome it draws.
  ///
  /// - Parameters:
  ///   - state: The chrome.
  ///   - isFullScreen: Whether the window is in full screen.
  package static func labelFullScreenButton(_ state: inout ViewerChromeState, isFullScreen: Bool) {
    state.fullScreen = isFullScreen ? ViewerWords.exitFullScreen : ViewerWords.fullScreen
    state.fullScreenSymbol = isFullScreen ? leaveSymbol : enterSymbol
  }

  private static let enterSymbol = "arrow.up.left.and.arrow.down.right"
  private static let leaveSymbol = "arrow.down.right.and.arrow.up.left"

  /// The phase to show: a new session that hasn't drawn yet shows the picture its reconnect paused, under
  /// Reconnecting, rather than a blank stage between the two; but not when the new session says why its picture won't
  /// come, which only its own phase can show.
  ///
  /// - Parameters:
  ///   - phase: Where the visit has got to.
  ///   - paused: The picture a reconnect paused, while one is under way.
  /// - Returns: The phase the window shows.
  package static func shown(_ phase: VisitPhase, paused: Watching?) -> VisitPhase {
    guard case .connected(let watching) = phase, let paused, !watching.pictureShown, watching.pictureProblem == nil,
      !watching.cantDecode
    else {
      return phase
    }
    return .reconnecting(paused)
  }

  private static func ended(
    _ ending: ViewerEnding,
    name: String,
    thisDevice: String,
    here: Here,
    macs: (other: String, here: String),
    pairAgainFailed: String?,
    routed: Bool,
    typed: Bool,
    code: ScannedCode?,
    canDownload: Bool,
    _ state: inout ViewerChromeState
  ) -> ViewerMessage {
    // A Mac known only by its code is dialled again with it while the code is good; after that only a new code helps.
    let scanAgain = next(ViewerWords.scanAgain, .scanAgain)
    let dialAgain = code.map { $0.isNew && !$0.isGood } == true ? scanAgain : next(ViewerWords.tryAgain, .again)
    switch ending {
    case .stopped:
      state.status = ViewerWords.stoppedState
      return ViewerMessage(
        device: macs.other,
        badge: grey(ViewerFigure.stopped),
        title: ViewerWords.stopped(name),
        body: ViewerWords.stoppedBody(name),
        secondary: close,
        action: next(ViewerWords.openAgain, .again)
      )
    case .cantReach(let afterDrop):
      state.status = afterDrop ? ViewerWords.lostState : ViewerWords.cantReachState
      // Where nothing ever answered: at a name typed, the name itself may be wrong.
      let never =
        if code?.isNew == true {
          ViewerWords.scannedCantReach(name, here: here)
        } else if typed {
          ViewerWords.typedCantReach
        } else if routed {
          ViewerWords.cantReachRoutedBody(name)
        } else {
          ViewerWords.cantReachBody(name)
        }
      return ViewerMessage(
        device: macs.other,
        badge: grey(ViewerFigure.noSignal),
        title: afterDrop ? ViewerWords.lost(name) : ViewerWords.cantReach(name),
        body: afterDrop ? ViewerWords.lostBody(name) : never,
        secondary: close,
        action: dialAgain
      )
    case .tailscaleOff:
      state.status = ViewerWords.cantReachState
      return ViewerMessage(
        device: macs.other,
        badge: grey(ViewerFigure.noSignal),
        title: ViewerWords.cantReach(name),
        body: ViewerWords.tailscaleOffBody(name),
        secondary: close,
        action: dialAgain
      )
    case .notApproved:
      state.status = ViewerWords.notAllowedState
      return ViewerMessage(
        device: macs.other,
        badge: grey(ViewerFigure.notAllowed),
        title: ViewerWords.notAllowed(name, here: here),
        // The Mac was asked with the code, which is used by now: asking again takes a new one.
        body: code == nil ? ViewerWords.notAllowedBody(name) : ViewerWords.scannedNotAllowedBody(name),
        secondary: close,
        action: code == nil ? next(ViewerWords.askAgain, .again) : scanAgain
      )
    case .lostPairing:
      state.status = ViewerWords.lostPairingState
      return ViewerMessage(
        device: macs.other,
        badge: grey(ViewerFigure.unpaired),
        title: ViewerWords.lostPairing(name),
        body: ViewerWords.lostPairingBody(name, thisDevice, here: here),
        secondary: close,
        action: next(ViewerWords.tryAgain, .again),
        help: ViewerWords.onMac(name),
        helpPath: ViewerWords.forgetPath(thisDevice)
      )
    case .otherKey where code?.isNew == true:
      // The dial took only the key in the code, so whoever answered isn't the Mac whose screen was scanned.
      state.status = ViewerWords.cantReachState
      return ViewerMessage(
        device: macs.other,
        badge: grey(ViewerFigure.caution),
        title: ViewerWords.anotherMacAnswered,
        body: ViewerWords.anotherMacBody(name),
        secondary: close,
        action: scanAgain
      )
    case .otherKey:
      // Take care: Return closes, so pairing with a Mac that may not be this one's is always a choice.
      state.status = ViewerWords.otherKeyState
      state.dot = .waiting
      return ViewerMessage(
        device: macs.other,
        badge: orange(ViewerFigure.caution),
        title: ViewerWords.otherKey(name),
        body: ViewerWords.otherKeyBody,
        secondary: ViewerAction(title: ViewerWords.pairAgain, event: .pairAgain),
        action: next(ViewerWords.close, .close),
        help: pairAgainFailed
      )
    case .otherVersion(newer: true):
      state.status = ViewerWords.needsUpdateState
      // Where there is nowhere to get the newer Echo from yet, Close is the next step.
      return ViewerMessage(
        device: macs.here,
        badge: grey(ViewerFigure.download),
        title: ViewerWords.newerThere(name),
        body: ViewerWords.newerThereBody(name, here: here),
        secondary: canDownload ? close : nil,
        action: canDownload ? next(ViewerWords.downloadUpdate, .download) : next(ViewerWords.close, .close)
      )
    case .otherVersion(newer: false):
      state.status = ViewerWords.otherVersionState
      return ViewerMessage(
        device: macs.other,
        badge: grey(ViewerFigure.download),
        title: ViewerWords.olderThere(name),
        body: ViewerWords.olderThereBody(name, here: here),
        secondary: close,
        action: next(ViewerWords.tryAgain, .again)
      )
    case .cantDraw:
      // Nothing here can change it, so nothing offers to try again.
      state.status = ViewerWords.noPictureState
      return ViewerMessage(
        device: macs.here,
        badge: grey(ViewerFigure.failed),
        title: ViewerWords.cantDrawTitle(here),
        body: ViewerWords.cantDraw(name),
        action: next(ViewerWords.close, .close)
      )
    case .otherMacPaired:
      // Close alone: a paired Mac's place is freed by the person forgetting it, never by a code or a button here.
      state.status = ViewerWords.otherKeyState
      state.dot = .waiting
      return ViewerMessage(
        device: macs.other,
        badge: orange(ViewerFigure.caution),
        title: ViewerWords.codeForAnotherMac,
        body: ViewerWords.codeForAnotherMacBody(name),
        action: next(ViewerWords.close, .close)
      )
    case .inviteSpent(let used):
      // The code is good no more, so nothing offers to ask again with it.
      state.status = ViewerWords.notAllowedState
      return ViewerMessage(
        device: macs.other,
        badge: grey(ViewerFigure.notAllowed),
        title: used ? ViewerWords.codeUsed : ViewerWords.codeRanOut,
        body: used ? ViewerWords.codeUsedBody(name) : ViewerWords.codeRanOutBody(name),
        secondary: close,
        action: scanAgain
      )
    case .codesDiffer:
      state.status = ViewerWords.codesDifferState
      return ViewerMessage(
        device: macs.other,
        badge: grey(ViewerFigure.differ),
        title: ViewerWords.nothingShared,
        body: ViewerWords.codesDifferBody(name, here: here),
        secondary: ViewerAction(title: ViewerWords.tryAgain, event: .again),
        action: next(ViewerWords.close, .close)
      )
    }
  }

  private static func picture(
    _ state: inout ViewerChromeState,
    _ watching: Watching,
    name: String,
    here: Here,
    macs: (other: String, here: String),
    mode: ViewerMode,
    passingNote: String?,
    connectingShown: Bool,
    stillWaiting: Bool,
    saving: SavingShown?,
    carried: DataCount
  ) {
    if watching.displays.count > 1 {
      state.displays = watching.displays.enumerated()
        .map { index, display in display.name.isEmpty ? ViewerWords.display(index + 1) : display.name }
      let shown = watching.displays.firstIndex { $0.id == watching.display?.id } ?? 0
      state.shownDisplayName = state.displays[shown]
      state.shownDisplay = shown
    }
    if watching.locked {
      state.status = ViewerWords.lockedState
      state.dot = .waiting
      state.message = ViewerMessage(
        device: macs.other,
        badge: orange(ViewerFigure.locked),
        title: ViewerWords.locked(name),
        body: ViewerWords.lockedBody(name),
        waiting: ViewerWords.waitingToUnlock(name)
      )
      return
    }
    // Only a Mac without Screen Recording waits on someone there; any other stop can be tried again from here.
    if watching.pictureProblem == .screenRecordingOff {
      state.status = ViewerWords.waitingTitle(name)
      state.dot = .waiting
      state.message = ViewerMessage(
        device: macs.other,
        badge: orange(ViewerFigure.recording),
        title: ViewerWords.noPicture(name),
        body: ViewerWords.noPictureBody(name),
        waiting: ViewerWords.waitingFor(name)
      )
      return
    }
    if watching.pictureProblem != nil {
      state.status = ViewerWords.noPictureState
      state.message = ViewerMessage(
        device: macs.other,
        badge: grey(ViewerFigure.failed),
        title: ViewerWords.pictureStopped(name),
        body: ViewerWords.pictureStoppedBody(name),
        action: next(ViewerWords.tryAgain, .retryPicture),
        help: ViewerWords.pictureStoppedHelp(name)
      )
      return
    }
    if watching.cantDecode {
      state.status = ViewerWords.noPictureState
      state.message = ViewerMessage(
        device: macs.here,
        badge: grey(ViewerFigure.failed),
        title: ViewerWords.cantDecode(name, here: here),
        body: ViewerWords.cantDecodeBody,
        action: next(ViewerWords.tryAgain, .retryPicture),
        help: ViewerWords.cantDecodeHelp(here)
      )
      return
    }
    // Until a frame is drawn, the stage stays as it was: the Mac's page for a quick connect, Connecting once it has
    // taken a moment, so nothing flashes between the two or fades in before there is a picture to show. The Mac let
    // this one in, so Disconnect keeps its place in the header, the one way out: the picture may wait on that Mac
    // until the person disconnects, as while its display sleeps.
    guard watching.display != nil, watching.pictureShown, !watching.retrying else {
      state.status = ViewerWords.connectingState
      state.dot = .waiting
      state.message = connectingShown || watching.retrying ? connecting(name, still: stillWaiting, cancel: false) : nil
      return
    }
    state.hasPicture = true
    let device = saving.map {
      [
        savingLine($0, here: here),
        StatsLine(label: ViewerWords.thisVisit, value: size(carried.sentBytes + carried.receivedBytes)),
      ]
    }
    state.statsLines = state.showsStats ? stats(watching, device: device ?? []) : []
    state.canControl = watching.control == .allowed
    state.mode = state.canControl ? mode : .watching
    state.status =
      !state.canControl
      ? ViewerWords.watchingOnlyState
      : state.mode == .controlling ? ViewerWords.controlling : ViewerWords.watching
    state.dot = state.mode == .controlling ? .acting : .live
    switch watching.control {
    case .needsAccessibility:
      state.note = ViewerWords.needsAccessibility(name)
    case .watchOnly:
      state.note = ViewerWords.watchOnly(name)
    case .allowed:
      state.note = passingNote
    }
    if let saving {
      state.saving = savingMark(saving, here: here)
      state.savingCard = savingCard(saving, name: name, here: here)
      // Why the picture is slower gives way to a note already there.
      state.note = state.note ?? saving.note.map { ViewerWords.savingNote($0, name: name, here: here) }
    }
  }

  // Connecting, with Cancel under its words only until the Mac lets this one in, when Disconnect in the header takes
  // its place.
  private static func connecting(_ name: String, still: Bool, cancel: Bool) -> ViewerMessage {
    ViewerMessage(
      isBusy: true,
      title: still ? ViewerWords.stillConnecting(name) : ViewerWords.connecting(name),
      body: still ? ViewerWords.awakeAndOnline(name) : ViewerWords.connectingBody,
      secondary: cancel ? ViewerAction(title: ViewerWords.cancel, event: .leave) : nil
    )
  }

  private static func compare(_ name: String, code: PairingCode, here: Here) -> ViewerMessage {
    ViewerMessage(
      title: ViewerWords.checkCode(name),
      body: ViewerWords.checkCodeBody(name, here: here),
      codeLabel: ViewerWords.thisDeviceShows(here),
      code: code.grouped,
      secondary: ViewerAction(title: ViewerWords.theyDontMatch, event: .codesDiffer),
      action: next(ViewerWords.codesMatch, .codesMatch)
    )
  }

  // After a scan there is no code to name: only the wait shows.
  private static func allowThere(_ name: String, device: String, code: PairingCode?) -> ViewerMessage {
    ViewerMessage(
      device: device,
      badge: orange(ViewerFigure.matched),
      title: ViewerWords.waitingTitle(name),
      body: ViewerWords.clickAllowThere(name),
      waiting: code.map { ViewerWords.codeMatched($0.grouped.inSentence) }
    )
  }

  private static let close = ViewerAction(title: ViewerWords.close, event: .close)

  // The next step: drawn in the accent, and pressed by Return.
  private static func next(_ title: String, _ event: ViewerEvent) -> ViewerAction {
    ViewerAction(title: title, event: event, isDefault: true)
  }

  // Grey: it ended, and nothing is pending.
  private static func grey(_ symbol: String) -> ViewerBadge {
    ViewerBadge(symbol: symbol, tone: .ended)
  }

  // Orange: waiting on someone, or take care.
  private static func orange(_ symbol: String) -> ViewerBadge {
    ViewerBadge(symbol: symbol, tone: .waiting)
  }

  /// The stats card: how long a picture takes from screen to screen (the median, and the slowest twentieth), how
  /// often and how large it comes, the round trip, where the time goes, how sharp it is, and how many are late; and
  /// last, the device's own, such as why it saves and the data the visit has used.
  static func stats(_ watching: Watching, device: [StatsLine] = []) -> [StatsLine] {
    let summary = watching.stats
    let lines = [
      StatsLine(label: ViewerWords.delay, value: delay(summary)),
      StatsLine(label: ViewerWords.frames, value: summary.map { ViewerWords.perSecond($0.framesPerSecond) } ?? none),
      StatsLine(
        label: ViewerWords.picture,
        value: watching.stream.map { ViewerWords.size($0.width, $0.height) } ?? none
      ),
      StatsLine(label: ViewerWords.data, value: summary.map { bytes($0.bytesPerSecond) } ?? none),
      StatsLine(label: ViewerWords.roundTrip, value: milliseconds(watching.roundTrip)),
      StatsLine(label: ViewerWords.encode, value: milliseconds(summary?.encode)),
      StatsLine(label: ViewerWords.network, value: milliseconds(summary?.network)),
      StatsLine(label: ViewerWords.decode, value: milliseconds(summary?.decode)),
      StatsLine(label: ViewerWords.draw, value: milliseconds(summary?.present)),
      StatsLine(label: ViewerWords.quality, value: summary.map { ViewerWords.qp($0.qp) } ?? none),
      StatsLine(label: ViewerWords.late, value: summary.map { ViewerWords.lateFrames($0.late) } ?? none),
    ]
    return lines + device
  }

  private static func delay(_ summary: StatsSummary?) -> String {
    guard let median = summary?.glass, let slowest = summary?.glassSlowest else {
      return none
    }
    return ViewerWords.delay(milliseconds(median), slowest: milliseconds(slowest))
  }

  private static let none = ViewerWords.none

  private static func milliseconds(_ duration: Duration?) -> String {
    guard let duration else {
      return none
    }
    return duration.formatted(.units(allowed: [.milliseconds], width: .narrow, fractionalPart: .hide))
  }

  private static func bytes(_ count: Int) -> String {
    ViewerWords.bytes(size(count))
  }

  // A count of bytes as a person reads it, such as 38 MB.
  private static func size(_ count: Int) -> String {
    ByteCountFormatter.string(fromByteCount: Int64(count), countStyle: .decimal)
  }
}
