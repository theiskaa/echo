import Foundation

extension OperatingSystemVersion {
  /// A macOS that names every permission as before macOS 27.
  static let tahoe = OperatingSystemVersion(majorVersion: 26, minorVersion: 0, patchVersion: 0)
  /// The first macOS with its own name for Accessibility.
  static let macOS27 = OperatingSystemVersion(majorVersion: 27, minorVersion: 0, patchVersion: 0)
}
