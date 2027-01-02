import EchoLink
import EchoModel

/// Which visit a Mac asked for, a serial or Pair Again… is about.
extension VisitState {
  /// Whether a Mac asked for is the one under way, at its address or wherever else a look found it: it only comes
  /// forward. By its key alone when both keys are known, so another paired Mac answering at the same address is never
  /// taken for it. A visit that ended gives way instead.
  ///
  /// - Parameters:
  ///   - address: The address asked for.
  ///   - key: The key the Mac there was paired with, if it was.
  /// - Returns: Whether the visit under way is to that Mac.
  func isVisiting(_ address: String, key: KeyHash?) -> Bool {
    guard let opened, !isEnded else {
      return false
    }
    if let key, let known = opened.key {
      return key == known
    }
    return opened.address == address || opened.choiceID == ListedMac.choiceID(key: key, address: address)
  }

  /// How the person last chose to have a Mac in the visit to it that ended and still shows or is said on its row: one
  /// opened again from there comes that way, as with Try Again. By its key alone, so never another Mac at its address,
  /// nor one paired again since.
  ///
  /// - Parameter key: The key the Mac asked for was paired with, if it was.
  /// - Returns: The way; nil where they chose none, or no visit to it ended so.
  func chosenBefore(_ key: KeyHash?) -> ViewerMode? {
    guard isEnded, let key, opened?.key == key else {
      return nil
    }
    return lastChosen
  }

  /// The Mac whose pinned key Pair Again… forgets: the one open, while its visit ended on another key.
  var pairsAgain: VisitOpened? {
    guard case .ended(.otherKey) = phase else {
      return nil
    }
    return opened
  }

  /// Whether a serial is the visit's now, so what a session left behind still says changes nothing.
  ///
  /// - Parameter serial: The serial a session, a question or a wait began under.
  /// - Returns: Whether it is.
  func isCurrent(_ serial: Int) -> Bool {
    opened?.serial == serial
  }
}
