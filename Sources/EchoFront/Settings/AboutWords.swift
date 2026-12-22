import Foundation

/// The words of About, in the Mac's Settings.
package enum AboutWords {
  /// The note under the version.
  package static let note = String(
    localized: "Your Mac's screen comes straight to you.\nEcho has no account and no servers.",
    comment: "Settings › About: under the app's version"
  )

  /// The app's version and build: "Version 0.1.0 (1)".
  ///
  /// - Parameters:
  ///   - number: The version.
  ///   - build: The build.
  /// - Returns: The line.
  package static func version(_ number: String, _ build: String) -> String {
    String(localized: "Version \(number) (\(build))", comment: "Settings › About: the app's version and build")
  }
}
