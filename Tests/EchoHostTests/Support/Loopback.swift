import Foundation

/// Whether the tests that open real connections over this Mac's loopback were asked for. The default run uses no
/// network, so they are left out of it: `ECHO_LOOPBACK_TESTS=1 swift test --filter Loopback` runs them.
enum Loopback {
  static let isAsked = ProcessInfo.processInfo.environment["ECHO_LOOPBACK_TESTS"] != nil
}
