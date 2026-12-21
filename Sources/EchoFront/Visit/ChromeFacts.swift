import EchoLink
import EchoModel

/// Everything the chrome around and over a visit's picture is drawn from: the two Macs, where the visit has got to,
/// what the person chose, which waits have lasted, and what the device adds.
package struct ChromeFacts {
  /// The two Macs' names and icons, and the device this is; this device's name is for a fix the person at the other
  /// Mac makes.
  package var macs: VisitMacs
  /// Where the visit has got to.
  package var phase: VisitPhase
  /// Watching or controlling, as the person chose; while the picture is paused, what comes back with it.
  package var mode: ViewerMode
  /// Fit or 100%.
  package var scale: ViewerScale
  /// Whether the front end's own zoom is between Fit and 100%, or past it, so neither of the two shows chosen.
  package var between = false
  /// Whether the stats show.
  package var showsStats: Bool
  /// Whether connecting has lasted long enough to show.
  package var connectingShown: Bool
  /// Whether a paused picture has been paused long enough to say Reconnecting over it.
  package var reconnectingShown: Bool
  /// Whether the wait shown has lasted long enough to say what to check.
  package var stillWaiting: Bool
  /// A note shown for a few seconds, if any.
  package var passingNote: String?
  /// Where typing the other Mac's password at its lock screen stands.
  package var unlockTry = UnlockTry.ready
  /// Whether it isn't known yet if the other Mac lets this device unlock it, as while reconnecting.
  package var unlockUnknown = false
  /// Why Pair Again… couldn't forget the Mac at that address, if it couldn't.
  package var pairAgainFailed: String?
  /// Whether the other Mac has a route into the tailnet stored, so a dial that found nobody was also tried there.
  package var routed: Bool
  /// Whether the person typed the name or address, and no paired Mac is known there, so a dial that found nobody asks
  /// them to check it.
  package var typed: Bool
  /// The code the visit began with, scanned off the Mac's screen, if it did: its endings say to scan again where
  /// asking again with it can't help.
  package var code: ScannedCode?
  /// The shortcut that takes control and gives it back, as a menu or help writes it: "⌘Esc".
  package var keys: String
  /// The same shortcut as a key cap writes it: "⌘ Esc".
  package var keysCapped: String
  /// Whether the newer Echo a Mac asks for can be got here, so its message offers the download.
  package var canDownload: Bool
  /// What the device saves while it shows the Mac, and why; nil where the front end shows nothing of it.
  package var saving: SavingShown?
  /// Reads what the visit's links have carried, which the stats card shows while there is one: read only then, as
  /// adding up each session's count takes a lock on each. Nil where the visit's data isn't shown, which is not the
  /// same as none carried.
  package var carried: (() -> DataCount)?

  /// Creates the facts.
  ///
  /// - Parameters:
  ///   - macs: The two Macs' names and icons, and the device this is.
  ///   - phase: Where the visit has got to.
  ///   - mode: Watching or controlling, as the person chose.
  ///   - scale: Fit or 100%.
  ///   - showsStats: Whether the stats show.
  ///   - connectingShown: Whether connecting has lasted long enough to show.
  ///   - reconnectingShown: Whether a paused picture has been paused long enough to say Reconnecting over it.
  ///   - stillWaiting: Whether the wait shown has lasted long enough to say what to check.
  ///   - passingNote: A note shown for a few seconds, if any.
  ///   - pairAgainFailed: Why Pair Again… couldn't forget the Mac at that address, if it couldn't.
  ///   - routed: Whether the other Mac has a route into the tailnet stored.
  ///   - typed: Whether the person typed the name or address, and no paired Mac is known there.
  ///   - code: The code the visit began with, if it began with a scan.
  ///   - keys: The control shortcut as a menu or help writes it.
  ///   - keysCapped: The control shortcut as a key cap writes it.
  ///   - canDownload: Whether the newer Echo a Mac asks for can be got here.
  ///   - saving: What the device saves, where it saves.
  ///   - carried: Reads what the visit's links have carried, only where the stats card shows it; nil for no reader.
  package init(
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
    carried: (() -> DataCount)? = nil
  ) {
    self.macs = macs
    self.phase = phase
    self.mode = mode
    self.scale = scale
    self.showsStats = showsStats
    self.connectingShown = connectingShown
    self.reconnectingShown = reconnectingShown
    self.stillWaiting = stillWaiting
    self.passingNote = passingNote
    self.pairAgainFailed = pairAgainFailed
    self.routed = routed
    self.typed = typed
    self.code = code
    self.keys = keys
    self.keysCapped = keysCapped
    self.canDownload = canDownload
    self.saving = saving
    self.carried = carried
  }

  /// The other Mac's name as a sentence holds it; the header shows it as it is.
  var name: String {
    macs.name.inSentence
  }

  /// The device this is.
  var here: Here {
    macs.here
  }

  /// The other Mac's figure, on a message about it.
  var otherFigure: String {
    macs.icon.symbol
  }

  /// This device's figure, on a message about it.
  var hereFigure: String {
    macs.thisDeviceIcon.symbol
  }
}
