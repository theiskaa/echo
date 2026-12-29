import CoreGraphics
import EchoWire

/// What the shared Mac said of what can be opened there by name.
public enum ThingsHeard: Sendable, Equatable {
  /// Its windows and its apps.
  case things(MacThings)
  /// The menu commands of the app in front there.
  case commands(MenuCommands)
  /// The icon of an app it named, by the ask whose answer named it and its place there; nil where it has none.
  case icon(ask: UInt32, app: UInt16, CGImage?)
  /// What was named wasn't opened.
  case notOpened(ThingNotOpened)
}
