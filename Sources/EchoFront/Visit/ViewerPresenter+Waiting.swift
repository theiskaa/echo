import EchoLink
import EchoModel

/// What a visit says while it waits on the other Mac: connecting, comparing the code, waiting for Allow there, and
/// Echo reopening there.
extension ViewerPresenter {
  /// Connecting. The way out is the header's: Cancel until the Mac lets this one in, then Disconnect in its place.
  static func connecting(_ name: String, still: Bool) -> ViewerMessage {
    ViewerMessage(
      isBusy: true,
      title: still ? ViewerWords.stillConnecting(name) : ViewerWords.connecting(name),
      body: still ? ViewerWords.awakeAndOnline(name) : ViewerWords.connectingBody
    )
  }

  /// Pairing: the code to compare, then the wait for Allow there. It names the other Mac as it names itself, as its
  /// own screen does.
  static func pairing(_ facts: ChromeFacts, code: PairingCode?, matched: Bool) -> ViewerMessage {
    if let code, !matched {
      compare(facts.macs.ownName, device: facts.otherFigure, code: code, here: facts.here)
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

  // An iPad's or iPhone's page has room for the Mac over the words, as its other notes do; a Mac's card has none.
  private static func compare(_ name: String, device: String, code: PairingCode, here: Here) -> ViewerMessage {
    ViewerMessage(
      device: here.isTapped ? device : nil,
      title: ViewerWords.checkCode(name),
      body: ViewerWords.checkCodeBody(name, here: here),
      code: code.grouped,
      secondary: ViewerAction(title: ViewerWords.theyDontMatch, event: .codesDiffer),
      action: next(ViewerWords.codesMatch, .codesMatch)
    )
  }

  // After a scan there was no code to compare, so none is said to have matched.
  private static func allowThere(_ name: String, device: String, code: PairingCode?, here: Here) -> ViewerMessage {
    ViewerMessage(
      device: device,
      title: ViewerWords.allowTitle(name, here: here),
      body: ViewerWords.allowBody(name, here: here),
      done: code.map { ViewerWords.codeMatched($0.grouped.inSentence) }
    )
  }
}
