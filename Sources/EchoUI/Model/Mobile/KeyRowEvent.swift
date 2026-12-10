import SwiftUI

/// What the person does on the keys row, and what the window measures for it.
public enum KeyRowEvent: Equatable, Sendable {
  /// A finger landed on a key: it goes down, or, for More, steps to the next page.
  case press(KeyRowKey)
  /// The finger lifted, or its press ended without a lift, as when the system took the touch or the key went away: it
  /// goes up.
  case lift(KeyRowKey)
  /// The finger on the arrow pad is this far from where it landed.
  case slide(CGSize)
  /// VoiceOver, Full Keyboard Access or Switch Control pressed a key: it goes down and up together.
  case activate(KeyRowKey)
  /// The row laid its keys out on this many pages at its width.
  case fitted(pages: Int)
  /// The system's paste button read this text from the clipboard.
  case paste(String)
  /// The picture's room, at whose foot the row stands, and a key's width at the person's text size.
  case room(KeyRowRoom)
}
