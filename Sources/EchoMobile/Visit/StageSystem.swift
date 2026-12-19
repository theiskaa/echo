/// What the stage asks of the system as visits come and go: a seam, the app's own on iOS, and a test's own elsewhere.
nonisolated struct StageSystem: Sendable {
  /// Keeps the screen lit, or lets it sleep by its own idle timer.
  var keepsScreenLit: @MainActor @Sendable (Bool) -> Void
  /// Asks for time to finish in the background, calling `ranOut` if it runs out first, which must let it go at once.
  /// Returns the time taken, to let go of.
  var beginTime: @MainActor @Sendable (_ ranOut: @escaping @MainActor @Sendable () -> Void) -> Int
  /// Lets go of the time taken.
  var endTime: @MainActor @Sendable (Int) -> Void
}
