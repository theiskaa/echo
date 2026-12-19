import Foundation

/// Opening an app on this Mac, as a system action that is an app is carried out: a seam, live through `NSWorkspace`
/// and faked in tests.
struct SystemOpening: Sendable {
  /// Opens the app at a place, as Finder would: whether it opened.
  var open: @Sendable (_ app: URL) async -> Bool
}
