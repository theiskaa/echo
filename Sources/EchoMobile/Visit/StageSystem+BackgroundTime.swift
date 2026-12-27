extension StageSystem {
  // What the time taken is for, as the system's logs name it.
  private static let closing = "Close the visit's link"

  /// A system whose background time is asked of `time`, for closing the link of a visit paused or left.
  ///
  /// - Parameters:
  ///   - keepsScreenLit: Keeps the screen lit, or lets it sleep by its own idle timer.
  ///   - time: The app's background time.
  init(keepsScreenLit: @escaping @MainActor @Sendable (Bool) -> Void, time: BackgroundTime) {
    self.init(
      keepsScreenLit: keepsScreenLit,
      beginTime: { time.begin(named: Self.closing, ranOut: $0) },
      endTime: { time.end($0) }
    )
  }
}
