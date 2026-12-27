import EchoHost
import EchoLink

/// How the service sharing this Mac runs, stops and is told the person's answer to a request: a seam, the service's own
/// outside tests (``live``), where a test holds each run and each stop until it ends them.
nonisolated struct Serving: Sendable {
  /// Listens until cancelled, as ``HostService/run()`` does.
  var run: @Sendable (HostService) async throws(LinkError) -> Void
  /// Ends the session and returns once it is over, as ``HostService/stop(otherAccount:)`` does.
  var stop: @Sendable (HostService, _ otherAccount: Bool) async -> Void
  /// Tells it the answer to the request with this id, as ``HostService/decide(_:id:control:remember:hear:unlock:)``
  /// does, with exactly the choice given.
  var decide: @Sendable (HostService, _ allowed: Bool, _ id: String, _ choice: PromptChoice) async -> Void
}
