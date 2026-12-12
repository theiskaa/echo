extension HeldTransfers where Held == Offered {
  /// Keeps no fetch yet. A fetch kept is only what was copied, read where it lies or held as the picture's bytes, so
  /// throwing it away is letting it go.
  ///
  /// - Parameter pause: Waits out ``holds`` and ``settling``; the service's clock.
  init(pause: @escaping @Sendable (Duration) async throws -> Void) {
    self.init(pause: pause, discard: { _ in })
  }
}
