import EchoWire
import Foundation

/// What a viewer opens on this Mac by name, its windows, its apps and the menu commands of the app in front: a seam,
/// live over ``ThingsReader`` and faked in tests.
struct ThingsHere: Sendable {
  /// The windows on screen and the apps, read now for an ask; what they are numbered as stands until the next ask.
  var things: @Sendable (_ ask: UInt32) async -> MacThings
  /// The menu commands of the app in front, read now for the ask ``things`` was last read for.
  var commands: @Sendable (_ ask: UInt32) async -> MenuCommands
  /// A newer ask came: a menu still being read for the one before ends, so the new one waits for nothing.
  var hurry: @Sendable () -> Void
  /// The icon of an app that answer named; nil once a newer ask took its place, or for an app it didn't name.
  var icon: @Sendable (AppIconWanted) async -> AppIcon?
  /// The top of a window that answer named, as a JPEG of the size asked at most; nil where there is none.
  var picture: @Sendable (WindowPictureWanted) async -> Data?
  /// Opens one of what an ask's answer named, if it still goes just before: whether it did. An app is told to open and
  /// not waited for.
  var open: @Sendable (OpenThing, _ goes: @escaping @Sendable () -> Bool) async -> Bool

  /// A Mac that names nothing and opens nothing.
  static let none = ThingsHere(
    things: { MacThings(ask: $0, firstOf: [], apps: []) },
    commands: { MenuCommands(ask: $0, firstOf: []) },
    hurry: {},
    icon: { _ in nil },
    picture: { _ in nil },
    open: { _, _ in false }
  )
}
