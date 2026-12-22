import EchoLink
import EchoModel

/// What a visit says while it waits on the other Mac: connecting, comparing the code, waiting for Allow there, and
/// Echo reopening there.
extension ViewerPresenter {
  /// Connecting, with Cancel under its words only until the Mac lets this one in, when Disconnect in the header takes
  /// its place.
  static func connecting(_ name: String, still: Bool, cancel: Bool) -> ViewerMessage {
    ViewerMessage(
      isBusy: true,
      title: still ? ViewerWords.stillConnecting(name) : ViewerWords.connecting(name),
      body: still ? ViewerWords.awakeAndOnline(name) : ViewerWords.connectingBody,
      secondary: cancel ? ViewerAction(title: ViewerWords.cancel, event: .leave) : nil
    )
  }

  /// Pairing: the code to compare, then the wait for Allow there. It names the other Mac as it names itself, as its
  /// own screen does.
  static func pairing(_ facts: ChromeFacts, code: PairingCode?, matched: Bool) -> ViewerMessage {
    if let code, !matched {
      compare(facts.macs.ownName, code: code, here: facts.here)
    } else {
      allowThere(facts.macs.ownName, device: facts.otherFigure, code: code, here: facts.here)
    }
  }

  /// Echo quits and opens again on the other Mac, as after Screen Recording was turned on there.
  static func reopening(_ facts: ChromeFacts) -> ViewerMessage {
    ViewerMessage(
      device: facts.otherFigure,
      badge: orange(ViewerFigure.reopening),
      title: ViewerWords.reopening(facts.name),
      body: ViewerWords.reopeningBody(facts.here),
      waiting: ViewerWords.reconnecting
    )
  }

  private static func compare(_ name: String, code: PairingCode, here: Here) -> ViewerMessage {
    ViewerMessage(
      title: ViewerWords.checkCode(name, here: here),
      body: ViewerWords.checkCodeBody(name, here: here),
      codeLabel: here.isTapped ? nil : ViewerWords.thisMacShows,
      code: code.grouped,
      secondary: ViewerAction(title: ViewerWords.theyDontMatch, event: .codesDiffer),
      action: next(ViewerWords.codesMatch, .codesMatch)
    )
  }

  // After a scan there is no code to name: only the wait shows.
  private static func allowThere(_ name: String, device: String, code: PairingCode?, here: Here) -> ViewerMessage {
    ViewerMessage(
      device: device,
      badge: orange(ViewerFigure.matched),
      title: ViewerWords.allowTitle(name, here: here),
      body: ViewerWords.allowBody(name, here: here),
      waiting: code.map { ViewerWords.codeMatched($0.grouped.inSentence) }
    )
  }
}
