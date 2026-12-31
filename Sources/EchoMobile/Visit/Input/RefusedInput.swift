import EchoWire

/// What the visit let land nowhere on the Mac: a button's press, whose release, which still goes, the Mac takes for
/// nothing, and a scroll's beginning, whose rest never coasts. Pure.
nonisolated struct RefusedInput {
  private var presses: Set<UInt8> = []
  /// Whether the scroll under way began nowhere.
  private(set) var scroll = false

  /// A message is about to be sent: a scroll's beginning counts as gone nowhere until it lands.
  ///
  /// - Parameter message: The message.
  mutating func sending(_ message: InputMessage) {
    if Self.beginsScroll(message) {
      scroll = true
    }
  }

  /// Whether a message lands on the Mac: a release goes whatever the visit shows, but one whose press went nowhere
  /// moves nothing there.
  ///
  /// - Parameters:
  ///   - message: The message.
  ///   - went: Whether the visit let it go.
  /// - Returns: Whether it lands.
  mutating func landed(_ message: InputMessage, went: Bool) -> Bool {
    switch message {
    case .click(let click) where click.down:
      if went {
        presses.remove(click.button)
      } else {
        presses.insert(click.button)
      }
      return went
    case .click(let click):
      return presses.remove(click.button) == nil && went
    case .scroll where Self.beginsScroll(message):
      scroll = !went
      return went
    default:
      return went
    }
  }

  private static func beginsScroll(_ message: InputMessage) -> Bool {
    guard case .scroll(let scroll) = message else {
      return false
    }
    return scroll.phase == .began || scroll.phase == .mayBegin
  }
}
