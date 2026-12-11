import EchoUI

/// The strip of typed text over the keys row: what waits, an input method's composition, and the note, in the Mac's
/// name; only while text is held, and not while More's tray stands in its place. Pure.
enum TypingStripPresenter {
  /// The strip.
  ///
  /// - Parameters:
  ///   - typed: What the strip shows of what is typed.
  ///   - mac: The Mac's name.
  ///   - trayOpen: Whether More's tray is open.
  /// - Returns: The strip; nil while it doesn't show.
  static func state(_ typed: TypingShown, mac: String, trayOpen: Bool) -> TypingStripState? {
    guard typed.shows, !trayOpen else {
      return nil
    }
    let note: String? =
      switch typed.note {
      case .paused: MobileWords.typingPaused
      case .mayNotHaveReached: MobileWords.mayNotHaveReached(mac)
      case nil: nil
      }
    return TypingStripState(
      waiting: typed.waiting,
      composing: typed.composing,
      note: note,
      send: MobileWords.send,
      sendAndReturn: MobileWords.sendAndReturn,
      clear: MobileWords.clear,
      canSend: typed.sends
    )
  }
}
