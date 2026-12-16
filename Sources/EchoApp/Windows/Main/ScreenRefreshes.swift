import AppKit

/// The screen's refreshes a window moves on frame by frame (``WindowMotion``), the time they are told in, and the next
/// turn of the main thread, for a move with no time to take. The tests hand in their own, so a move steps one frame at
/// a time, at the moments they choose.
struct ScreenRefreshes: Sendable {
  /// The time now.
  var now: @MainActor @Sendable () -> Duration
  /// Calls `step` on each refresh of the screen `window` is on, with the time that refresh's frame reaches the screen,
  /// from now until the function it returns is called.
  var follow:
    @MainActor @Sendable (_ window: NSWindow, _ step: @escaping @MainActor @Sendable (Duration) -> Void) ->
      @MainActor @Sendable () -> Void
  /// Calls `work` on the next turn of the main thread, after the one under way.
  var nextTurn: @MainActor @Sendable (_ work: @escaping @MainActor @Sendable () -> Void) -> Void
}
