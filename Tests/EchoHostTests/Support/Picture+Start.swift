import EchoWire

@testable import EchoHost

extension Picture {
  /// Starts the picture for what the viewer shows, as the session attached now asks, or as none while none is, while
  /// the viewer wants it, as `wanted` says.
  ///
  /// - Parameters:
  ///   - viewport: What the viewer shows.
  ///   - wanted: Whether the viewer still wants it; always, unless said.
  /// - Returns: The new stream.
  /// - Throws: ``HostError`` when it can't start.
  func start(
    for viewport: Viewport,
    while wanted: @Sendable () -> Bool = { true }
  ) async throws(HostError) -> StreamStarted {
    try await start(for: viewport, by: attached, while: wanted)
  }
}
