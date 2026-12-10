import SwiftUI

/// What the person does on the keys row, and what the row tells of its layout.
public enum KeyRowEvent: Equatable, Sendable {
  /// A finger landed on a key: it goes down, or, for More, the next page shows.
  case press(KeyRowKey)
  /// The finger lifted: the key comes up, and a modifier's tap moves its latch on.
  case lift(KeyRowKey)
  /// The touch on a key ended with no lift, as when the system took it or the key went away: the key comes up, and a
  /// modifier's touch counts as no tap.
  case cancel(KeyRowKey)
  /// The finger on the arrow pad is this far from where it landed.
  case slide(CGSize)
  /// VoiceOver, Full Keyboard Access or Switch Control pressed a key: it goes down and up together.
  case activate(KeyRowKey)
  /// The row laid its keys out on this many pages at its width.
  case fitted(pages: Int)
  /// The system's paste button read this text from the clipboard.
  case paste(String)
}
