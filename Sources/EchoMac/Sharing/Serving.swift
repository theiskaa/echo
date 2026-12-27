import EchoHost
import EchoLink

/// How the service sharing this Mac runs and stops: a seam, the service's own outside tests (``live``), where a test
/// holds each run and each stop until it ends them.
nonisolated struct Serving: Sendable {
  /// Listens until cancelled, as ``HostService/run()`` does.
  var run: @Sendable (HostService) async throws(LinkError) -> Void
  /// Ends the session and returns once it is over, as ``HostService/stop(otherAccount:)`` does.
  var stop: @Sendable (HostService, _ otherAccount: Bool) async -> Void
}
