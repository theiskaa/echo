/// What the stage asks of the system as visits come and go: a seam, the app's own on iOS, and doing nothing elsewhere
/// and in tests unless a test gives its own.
struct StageSystem {
  /// Keeps the screen lit, or lets it sleep by its own idle timer.
  var keepsScreenLit: (Bool) -> Void
  /// Asks for time to finish in the background, calling `ranOut` if it runs out first, which must let it go at once.
  /// Returns the time taken, to let go of.
  var beginTime: (_ ranOut: @escaping @MainActor @Sendable () -> Void) -> Int
  /// Lets go of the time taken.
  var endTime: (Int) -> Void

  /// One that does nothing.
  static let inert = StageSystem(keepsScreenLit: { _ in }, beginTime: { _ in 0 }, endTime: { _ in })
}
