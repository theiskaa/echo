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
  /// The top of a window it named, by the ask whose answer named it and its id there; nil where it has none.
  case picture(ask: UInt32, window: UInt32, CGImage?)
  /// Where a window that was opened stands there now.
  case placed(WindowPlaced)
  /// What was named wasn't opened.
  case notOpened(ThingNotOpened)
}
