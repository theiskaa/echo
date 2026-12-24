import Foundation

/// Whether the tests that open real connections over this Mac's loopback were asked for. The default run uses no
/// network, so they are left out of it: `ECHO_LOOPBACK_TESTS=1 swift test --filter Loopback` runs them.
public enum Loopback {
  /// Whether they were asked for.
  public static let isAsked = ProcessInfo.processInfo.environment["ECHO_LOOPBACK_TESTS"] != nil

  /// A port for a test's listener: below 49,152, where the ones macOS lends to dials begin, as a listener can't have a
  /// port a dial of another test holds.
  public static func port() -> UInt16 {
    UInt16.random(in: 40_000..<49_152)
  }
}
