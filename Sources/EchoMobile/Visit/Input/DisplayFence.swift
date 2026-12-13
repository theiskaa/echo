import EchoWire

/// What waits while another of the Mac's displays is asked for and the Mac hasn't yet said it shows it: input that
/// lands at a place, the pointer's moves, a button going down and a scroll, would land on whichever display the Mac
/// posts to by then, at a place the person saw on another, so none of it goes. Keys and text go as ever, and so does
/// what ends something begun before: a button's release and a scroll's end. A button whose press waited never comes
/// up, as it never went down. Pure.
nonisolated struct DisplayFence: Equatable {
  /// Whether a display asked for isn't yet shown.
  private(set) var awaits = false
  // The buttons whose press waited, whose release goes nowhere.
  private var heldBack: Set<UInt8> = []

  /// Another display is asked for: what lands at a place waits until it shows.
  mutating func awaitDisplay() {
    awaits = true
  }

  /// The Mac shows the display asked for.
  mutating func displayShown() {
    awaits = false
  }

  /// Whether a message goes to the Mac now.
  ///
  /// - Parameter message: The message.
  /// - Returns: Whether it goes.
  mutating func passes(_ message: InputMessage) -> Bool {
    switch message {
    case .pointer:
      return !awaits
    case .click(let click) where click.down:
      if awaits {
        heldBack.insert(click.button)
      }
      return !awaits
    case .click(let click):
      return heldBack.remove(click.button) == nil
    case .scroll(let scroll):
      return !awaits || [.ended, .cancelled].contains(scroll.phase) || scroll.momentum == .ended
    case .letGo:
      heldBack = []
      return true
    default:
      return true
    }
  }
}
