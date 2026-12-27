import Foundation
import Synchronization

/// Whether the tests that open real connections over this Mac's loopback were asked for. The default run uses no
/// network, so they are left out of it: `ECHO_LOOPBACK_TESTS=1 swift test --no-parallel --filter Loopback` runs them,
/// one at a time, as one queue of Network's serves every connection here and side by side some wait past their limit.
public enum Loopback {
  /// Whether they were asked for.
  public static let isAsked = ProcessInfo.processInfo.environment["ECHO_LOOPBACK_TESTS"] != nil

  // Below 49,152, where the ones macOS lends to dials begin, as a listener can't have a port a dial of another test
  // holds.
  private static let ports: Range<UInt16> = 40_000..<49_152
  // How many were handed out, from a random start. For the whole process, as its tests listen side by side: two that
  // drew the same port at random heard each other's viewers, and both failed.
  private static let handedOut = Atomic(Int.random(in: 0..<ports.count))

  /// A port for a test's listener, which no other test of this run has.
  public static func port() -> UInt16 {
    let turn = handedOut.add(1, ordering: .relaxed).oldValue
    return ports.lowerBound + UInt16(turn % ports.count)
  }
}
