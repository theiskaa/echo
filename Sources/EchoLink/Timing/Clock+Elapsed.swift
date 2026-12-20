extension Clock where Duration == Swift.Duration {
  /// The time since now on this clock, read whenever asked.
  ///
  /// - Returns: Reads the time gone by since this call.
  public func elapsed() -> @Sendable () -> Duration {
    let start = now
    return { start.duration(to: self.now) }
  }
}
