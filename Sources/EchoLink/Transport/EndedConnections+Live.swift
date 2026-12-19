import Foundation

extension EndedConnections {
  /// Whether this device keeps what it takes for good (``keptForGood(macOS:)``), by the system it runs on, read once.
  package static let forGood: Bool = {
    #if os(macOS)
      keptForGood(macOS: ProcessInfo.processInfo.operatingSystemVersion.majorVersion)
    #else
      keptForGood(macOS: nil)
    #endif
  }()

  /// What this device keeps, under its rule.
  package static let kept = KeptParts(most: most, forGood: forGood)
}
