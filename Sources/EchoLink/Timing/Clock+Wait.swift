extension Clock where Duration == Swift.Duration {
  /// A wait for `duration` from now, its deadline fixed as this is called, however late the wait itself begins.
  ///
  /// - Parameter duration: How long from now.
  /// - Returns: Waits until the deadline; throws when its task is cancelled.
  public func wait(_ duration: Duration) -> @Sendable () async throws -> Void {
    let deadline = now.advanced(by: duration)
    return { try await self.sleep(until: deadline, tolerance: nil) }
  }
}
