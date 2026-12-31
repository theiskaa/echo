import AppKit

/// An app open on this Mac, as `NSWorkspace` lists it, never Echo itself or another copy of it.
struct RunningApp: Sendable {
  /// Its process.
  let process: pid_t
  /// Its name, as the Dock shows it.
  let name: String
  /// Where it is; nil for a process that is no app in a folder.
  let url: URL?
  /// Whether it is one the Dock shows, rather than one that lives in the menu bar or has no window.
  let isInDock: Bool

  /// The apps open now.
  ///
  /// - Returns: The apps.
  @MainActor
  static func all() -> [RunningApp] {
    NSWorkspace.shared.runningApplications.compactMap(RunningApp.init)
  }

  /// The app in front now; nil while that is Echo.
  ///
  /// - Returns: The app.
  @MainActor
  static func front() -> RunningApp? {
    NSWorkspace.shared.frontmostApplication.flatMap(RunningApp.init)
  }

  /// Whether what is at a place is Echo, whatever the copy is called.
  ///
  /// - Parameter app: The app's place.
  /// - Returns: Whether it is.
  static func isEcho(_ app: URL) -> Bool {
    Bundle(url: app)?.bundleIdentifier == own
  }

  private static let own = "dev.theiskaa.echo"

  private init?(_ app: NSRunningApplication) {
    guard app.processIdentifier != ProcessInfo.processInfo.processIdentifier, app.bundleIdentifier != Self.own else {
      return nil
    }
    process = app.processIdentifier
    name = app.localizedName ?? ""
    url = app.bundleURL
    isInDock = app.activationPolicy == .regular
  }
}
