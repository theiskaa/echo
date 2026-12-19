import AppKit
import SwiftUI

/// The one slide a window is on at a time, on the sidebar's spring (``FramePath/slide(from:to:still:velocity:)``): a
/// slide that comes mid-way takes over from where the window is at the speed it is going, and the one before is done.
/// Under Reduce Motion, and while the window is off the screen, where it has no refreshes to move on, a move is at
/// once. Whatever else takes the frame, a resize or full screen, lets the slide go where the window is; closing puts
/// the window at the frame it was going to.
final class WindowSlider {
  private weak var window: NSWindow?
  private let refreshes: ScreenRefreshes
  private let reduceMotion: @MainActor @Sendable () -> Bool
  private var sliding: WindowMotion?

  /// A slider for `window`.
  ///
  /// - Parameters:
  ///   - window: The window it moves.
  ///   - refreshes: The screen's refreshes it steps on.
  ///   - reduceMotion: Whether Reduce Motion is on, read as each move sets off.
  init(
    _ window: NSWindow,
    refreshes: ScreenRefreshes,
    reduceMotion: @escaping @MainActor @Sendable () -> Bool
  ) {
    self.window = window
    self.refreshes = refreshes
    self.reduceMotion = reduceMotion
  }

  /// Moves the window to `target`, then calls `done` after this returns.
  ///
  /// - Parameters:
  ///   - target: The frame it goes to.
  ///   - done: Called once it is there, or once a newer move, a resize, full screen or closing has taken over.
  func move(to target: CGRect, then done: @escaping @MainActor () -> Void) {
    guard let window else {
      return
    }
    let velocity = sliding?.velocity ?? .zero
    sliding?.stop()
    let still = reduceMotion() || !window.isVisible
    let path = FramePath.slide(from: window.frame, to: target, still: still, velocity: velocity)
    sliding = WindowMotion(window, along: path, refreshes: refreshes, then: done)
  }

  /// Lets the slide go where the window is, as something else takes the frame.
  func release() {
    sliding?.stop()
    sliding = nil
  }

  /// Puts the window at the frame the slide was going to, as it closes.
  func finish() {
    sliding?.finish()
    sliding = nil
  }
}
