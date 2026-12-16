import EchoWire

@testable import EchoHost

extension Picture {
  /// Starts the picture for what the viewer shows, as the session attached now asks, or as none while none is.
  ///
  /// - Parameter viewport: What the viewer shows.
  /// - Returns: The new stream.
  /// - Throws: ``HostError`` when it can't start.
  func start(for viewport: Viewport) async throws(HostError) -> StreamStarted {
    try await start(for: viewport, by: attached)
  }
}
