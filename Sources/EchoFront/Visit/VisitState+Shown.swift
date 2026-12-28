import EchoLink
import EchoModel
import EchoViewer

/// What a visit's state shows: to the list of Macs, to what follows Echo's state, and on the window.
extension VisitState {
  /// The address of the Mac open, until its visit ends, so the list of Macs can show which it is.
  var visiting: String? {
    isEnded ? nil : opened?.address
  }

  /// Where opening the Mac has got to, as the list of Macs follows it.
  var connection: Connection {
    guard let opened, isOpening else {
      return .idle
    }
    return .opening(opened.address)
  }

  /// Whether the menu bar says the Mac is being opened: while connecting or pairing, until a session knows the display
  /// it shows, and over a paused picture only once the window says Reconnecting over it too, so a silence a standby
  /// link takes over quickly changes nothing there.
  var isOpening: Bool {
    switch phase {
    case .connecting, .waiting:
      true
    case .reconnecting(let watching) where ReconnectRule.reopens(watching):
      true
    case .reconnecting:
      reconnectingShown
    case .connected(let watching) where watching.silent || paused != nil:
      reconnectingShown
    case .connected(let watching):
      watching.display == nil
    case .ended:
      false
    }
  }

  /// Whether the screen should stay lit for the picture, as the session under way judges it.
  var screenAwake: Bool {
    guard case .connected(let watching) = phase else {
      return false
    }
    return watching.screenAwake
  }

  /// The phase the window shows: the picture a reconnect paused, until the new session draws or says why it can't.
  var shownPhase: VisitPhase {
    ViewerPresenter.shown(phase, paused: paused?.picture)
  }

  /// The visit's two Macs as the person named them, the other by what stays the same wherever a look finds it.
  ///
  /// - Parameter facts: This device's name and the names and icons chosen.
  /// - Returns: The two Macs.
  func macs(_ facts: VisitFacts) -> VisitMacs {
    VisitMacs(
      own: opened?.name ?? "",
      id: opened?.choiceID ?? "",
      thisDevice: facts.name,
      looks: facts.looks,
      here: facts.here
    )
  }

  /// Everything the visit's chrome is drawn from, before its files are drawn in.
  ///
  /// - Parameters:
  ///   - facts: This device's name and the person's choices, as they are now.
  ///   - carried: Reads what the visit's links have carried, only where the stats card shows it.
  /// - Returns: The facts, the visit's data among them only where the device saves, as a Mac shows none of it.
  func chromeFacts(
    _ facts: VisitFacts,
    carried: @escaping () -> DataCount
  ) -> ChromeFacts {
    let isNew = opened?.key == nil
    var made = ChromeFacts(
      macs: macs(facts),
      phase: shownPhase,
      mode: chosen,
      scale: scale,
      showsStats: showsStats,
      connectingShown: connectingShown,
      reconnectingShown: reconnectingShown,
      stillWaiting: stillWaiting,
      passingNote: passingNote,
      pairAgainFailed: pairAgainFailed,
      routed: routed,
      typed: opened?.typed == true && isNew,
      code: opened?.scanned == true ? ScannedCode(isNew: isNew, isGood: opened?.invite != nil) : nil,
      keys: facts.shortcut.shown,
      keysCapped: facts.shortcut.capped,
      saving: facts.saving,
      carried: facts.saving == nil ? nil : carried
    )
    made.between = zoom.between
    made.unlockTry = unlockTry
    made.keptDisplay = opened.flatMap { facts.keptDisplays[$0.choiceID] }
    return made
  }

  /// The visit as the main window shows it.
  ///
  /// - Parameters:
  ///   - chrome: What it shows, its files drawn in.
  ///   - icon: The Mac's icon.
  /// - Returns: The visit; nil while no Mac is open.
  func shown(_ chrome: ViewerChromeState, icon: MacIcon) -> VisitShown? {
    opened.map { opened in
      VisitShown(
        address: opened.address,
        choiceID: opened.choiceID,
        serial: opened.serial,
        opening: opened.opening,
        chrome: chrome,
        letIn: isLetIn,
        ended: isEnded,
        unanswered: phase.isUnanswered,
        pairing: phase.isPairing,
        onStage: onStage,
        pulse: pulse,
        switches: switches,
        takenFor: mode == .controlling ? takenFor : nil,
        startedControlled: cameControlled && chosen == .controlling,
        typed: opened.typed,
        scanned: opened.scanned,
        icon: icon
      )
    }
  }

  /// What the View menu shows of the visit: as the window shows it, so watch-only is watching, and a paused picture is
  /// controlling only while control comes back with it. Its sound item does what the speaker over the picture does.
  ///
  /// - Parameter chrome: What the window shows, its files drawn in.
  /// - Returns: The menu's state.
  func menu(_ chrome: ViewerChromeState) -> ViewerMenuState {
    let live = if case .connected = phase { true } else { false }
    return ViewerMenuState(
      connected: chrome.hasPicture,
      canControl: chrome.canControl || chrome.controlReturns,
      leave: watched?.control ?? .allowed,
      controlling: chrome.chosen == .controlling,
      showsStats: showsStats,
      scale: scale,
      zoom: zoom,
      scales: chrome.hasPicture && live,
      sends: live && InputRoute.reaches(chrome),
      soundHears: chrome.sound?.pressHears,
      soundTitle: chrome.sound.map { sound in
        sound.pressHears ? ViewerWords.hearSound(chrome.name) : ViewerWords.muteSound(chrome.name)
      }
    )
  }
}
