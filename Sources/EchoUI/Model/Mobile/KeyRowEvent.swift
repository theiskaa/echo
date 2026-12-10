import SwiftUI

/// What the person does on the keys row, and what the row tells of its layout.
public enum KeyRowEvent: Equatable, Sendable {
  /// A finger landed on a key: it goes down, or, for More, its tray opens or closes.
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
  /// The paste tip's Open Settings: Echo's page in the system's Settings, where Paste from Other Apps is set.
  case openSettings
}
