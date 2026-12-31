import EchoFront
import EchoWire

/// Watches ⌘'s last press beside the scene resigning active, as ⌘Tab, ⌘Space or ⌘H take the person to the iPad's own,
/// for the line that says how to send them to the Mac (``SwitchHint``). Pure.
nonisolated struct SwitchWatch {
  private var command: CommandPress?
  private var resigned: Duration?

  /// A modifier key went down or came up. ⌘ going down starts its press, unless the other ⌘ already did; the last ⌘
  /// coming up ends it.
  ///
  /// - Parameters:
  ///   - code: The key.
  ///   - down: Whether it went down.
  ///   - held: The modifiers held after it.
  ///   - time: When, on the presses' clock.
  mutating func modifier(_ code: UInt16, down: Bool, held: Modifiers, at time: Duration) {
    guard code == KeyCode.leftCommand || code == KeyCode.rightCommand else {
      return
    }
    if down {
      if command == nil || command?.up != nil {
        command = CommandPress(down: time)
      }
    } else if !held.contains(.command) {
      command?.up = time
    }
  }

  /// Another key went down with ⌘ held.
  mutating func otherKey() {
    command?.otherKey = true
  }

  /// The scene resigned active.
  ///
  /// - Parameter time: When, on the presses' clock.
  mutating func resigned(at time: Duration) {
    resigned = time
  }

  /// The scene is active again: the line to show about how it left, if any. Asked once a leaving.
  ///
  /// - Parameter shown: How many times the line has shown before.
  /// - Returns: The line, or nil for none.
  mutating func line(shown: Int) -> SwitchHint? {
    defer { self = SwitchWatch() }
    guard let resigned, let command else {
      return nil
    }
    return SwitchHint.after(command, resigned: resigned, shown: shown)
  }
}
