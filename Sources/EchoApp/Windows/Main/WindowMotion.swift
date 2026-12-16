import AppKit
import SwiftUI

/// A window moving along a ``FramePath`` frame by frame on its screen's refreshes (``ScreenRefreshes``), until it is at
/// the frame it goes to, when it is told done. With no time to take, or nowhere to go, it is there at once, follows no
/// refresh, and is told done on the next turn. Driven here rather than by AppKit's animator, which can set the frame at
/// once instead of moving it, and whose frames can't be stepped one at a time.
final class WindowMotion {
  private let path: FramePath
  private let refreshes: ScreenRefreshes
  private let started: Duration
  private weak var window: NSWindow?
  private var unfollow: (@MainActor @Sendable () -> Void)?
  private var done: (() -> Void)?

  /// Sets `window` off along `path`, from now.
  ///
  /// - Parameters:
  ///   - window: The window.
  ///   - path: Where it goes, and how long it takes.
  ///   - refreshes: The screen's refreshes it steps on.
  ///   - done: Told once, after this returns, as the window is at the frame it goes to, or as it is stopped.
  init(
    _ window: NSWindow,
    along path: FramePath,
    refreshes: ScreenRefreshes,
    then done: @escaping () -> Void = {}
  ) {
    self.window = window
    self.path = path
    self.refreshes = refreshes
    self.done = done
    started = refreshes.now()
    guard path.duration > 0, path.from != path.to else {
      if window.frame != path.to {
        window.setFrame(path.to, display: true)
      }
      refreshes.nextTurn {
        self.stop()
      }
      return
    }
    // The refreshes hold the motion until it stops.
    unfollow = refreshes.follow(window) { time in
      self.step(at: time)
    }
  }

  /// How fast the window is going now, for a move that takes over from this one.
  var velocity: CGRect.AnimatableData {
    path.velocity(at: (refreshes.now() - started) / .seconds(1))
  }

  /// Leaves the window where it is, as it lands, closes or another move takes over, and tells done.
  func stop() {
    unfollow?()
    unfollow = nil
    let done = done
    self.done = nil
    done?()
  }

  /// Puts the window at the frame it goes to at once, as it closes, and tells done.
  func finish() {
    stop()
    if let window, window.frame != path.to {
      window.setFrame(path.to, display: true)
    }
  }

  /// Puts the window back where it set off, as the way out is refused.
  func undo() {
    stop()
    window?.setFrame(path.from, display: true)
  }

  // Each frame shows where the window is by the time that frame reaches the screen.
  private func step(at time: Duration) {
    let elapsed = (time - started) / .seconds(1)
    window?.setFrame(path.frame(at: elapsed), display: true)
    if elapsed >= path.duration {
      stop()
    }
  }
}
