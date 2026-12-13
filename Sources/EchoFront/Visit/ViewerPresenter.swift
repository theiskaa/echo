import EchoLink
import EchoUI
import EchoViewer
import EchoWire

/// What a visit shows on the main window's card and in its header, from where the visit has got to.
package enum ViewerPresenter {
  /// What a stage with no picture says: the header's state and its dot, and the card's message.
  struct Said {
    var status: String
    var dot = ViewerDot.resting
    var message: ViewerMessage
  }

  /// The chrome.
  ///
  /// - Parameter facts: Everything it is drawn from.
  /// - Returns: What the window draws around and over the picture.
  package static func chrome(_ facts: ChromeFacts) -> ViewerChromeState {
    var state = resting(facts)
    switch facts.phase {
    case .connecting:
      // Cancel is under the words once connecting shows; until then the Mac's page stays, with nothing to cancel.
      state.status = ViewerWords.connectingState
      state.dot = .waiting
      state.trailing = nil
      state.message = facts.connectingShown ? connecting(facts.name, still: facts.stillWaiting, cancel: true) : nil
    case .waiting(let code, let matched):
      state.status = ViewerWords.waitingState
      state.dot = .waiting
      state.trailing = ViewerWords.cancel
      state.message = pairing(facts, code: code, matched: matched)
    case .connected(let watching):
      picture(&state, watching, facts)
      // Silent: paused as while reconnecting, as a standby link may take over at any moment.
      if watching.silent {
        pause(&state, facts)
      }
    case .reconnecting(let watching) where ReconnectRule.reopens(watching):
      // It was showing why there was no picture, so there is none to pause: the window says what is happening.
      state.status = ViewerWords.reconnectingState
      state.dot = .waiting
      state.message = reopening(facts)
    case .reconnecting(let watching):
      // The paused picture is watched, with no note over it, and the wait is the pause's own.
      var paused = facts
      paused.mode = .watching
      paused.passingNote = nil
      paused.stillWaiting = false
      picture(&state, watching, paused)
      pause(&state, facts)
    case .ended(let ending):
      // The message has its own Close, which Esc presses.
      state.trailing = nil
      say(ended(ending, facts), in: &state)
      state.message?.escape = .close
    }
    nameShortcut(&state, keys: facts.keys)
    return state
  }

  /// The chrome, from its facts one by one.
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
    chrome(
      ChromeFacts(
        macs: macs,
        phase: phase,
        mode: mode,
        scale: scale,
        showsStats: showsStats,
        connectingShown: connectingShown,
        reconnectingShown: reconnectingShown,
        stillWaiting: stillWaiting,
        passingNote: passingNote,
        pairAgainFailed: pairAgainFailed,
        routed: routed,
        typed: typed,
        code: code,
        keys: keys,
        keysCapped: keysCapped,
        canDownload: canDownload,
        saving: saving,
        carried: carried
      )
    )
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
  /// come, a lock there among it, which only its own phase can show.
  ///
  /// - Parameters:
  ///   - phase: Where the visit has got to.
  ///   - paused: The picture a reconnect paused, while one is under way.
  /// - Returns: The phase the window shows.
  package static func shown(_ phase: VisitPhase, paused: Watching?) -> VisitPhase {
    guard case .connected(let watching) = phase, let paused, !watching.pictureShown, watching.pictureProblem == nil,
      !watching.cantDecode, !watching.locked
    else {
      return phase
    }
    return .reconnecting(paused)
  }

  /// Puts what a stage says in the header and on the card.
  static func say(_ said: Said, in state: inout ViewerChromeState) {
    state.status = said.status
    state.dot = said.dot
    state.message = said.message
  }

  static let close = ViewerAction(title: ViewerWords.close, event: .close)

  /// The next step: drawn in the accent, and pressed by Return.
  static func next(_ title: String, _ event: ViewerEvent) -> ViewerAction {
    ViewerAction(title: title, event: event, isDefault: true)
  }

  /// Grey: it ended, and nothing is pending.
  static func grey(_ symbol: String) -> ViewerBadge {
    ViewerBadge(symbol: symbol, tone: .ended)
  }

  /// Orange: waiting on someone, or take care.
  static func orange(_ symbol: String) -> ViewerBadge {
    ViewerBadge(symbol: symbol, tone: .waiting)
  }

  // The chrome before the visit's phase is drawn in: the names, the controls' words and the person's choices, with no
  // picture and nothing said.
  private static func resting(_ facts: ChromeFacts) -> ViewerChromeState {
    ViewerChromeState(
      name: facts.macs.name,
      status: "",
      screenLabel: ViewerWords.screen(of: facts.macs.name),
      dot: .resting,
      hasPicture: false,
      mode: .watching,
      canControl: false,
      watch: ViewerWords.watch,
      control: ViewerWords.control,
      stats: ViewerWords.stats,
      fit: ViewerWords.fit,
      actual: ViewerWords.actual,
      scale: facts.scale,
      modeLabel: ViewerWords.modeLabel,
      watchHelp: ViewerWords.watch,
      controlHelp: ViewerWords.control,
      scaleLabel: ViewerWords.scaleLabel,
      controlsMenu: MenuBarWords.view,
      fullScreen: ViewerWords.fullScreen,
      fullScreenSymbol: enterSymbol,
      displays: [],
      shownDisplayName: nil,
      showsStats: facts.showsStats,
      trailing: ViewerWords.disconnect,
      message: nil,
      reconnecting: nil,
      reconnectingDetail: nil,
      note: nil,
      controlNote: ControlNote(
        lead: ViewerWords.controlNote(facts.name),
        keys: facts.keysCapped,
        tail: ViewerWords.givesBack
      ),
      statsLines: []
    )
  }

  // The shortcut is named only while it does something; greyed out, Control says why, as the note does.
  private static func nameShortcut(_ state: inout ViewerChromeState, keys: String) {
    if state.canControl {
      state.watchHelp = ViewerWords.modeHelp(state.watch, keys: keys)
      state.controlHelp = ViewerWords.modeHelp(state.control, keys: keys)
      state.modeHint = ViewerWords.modeHint(to: state.chosen == .watching ? state.control : state.watch, keys: keys)
    } else if let note = state.note {
      state.controlHelp = note
      state.modeHint = note
    }
  }
}
