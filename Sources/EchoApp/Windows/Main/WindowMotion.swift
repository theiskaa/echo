import AppKit

/// A window moving along a ``FramePath`` frame by frame on its screen's refreshes (``ScreenRefreshes``), until it is at
/// the frame it goes to, when it is told done; with no time to take, it is there at once, and told done on the next
/// refresh. Driven here rather than by AppKit's animator, which can set the frame at once instead of moving it, and
/// whose frames can't be stepped one at a time.
final class WindowMotion {
  private let path: FramePath
  private let started: Duration
  private weak var window: NSWindow?
  private var unfollow: (() -> Void)?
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
    refreshes: ScreenRefreshes = .live,
    then done: @escaping () -> Void = {}
  ) {
    self.window = window
    self.path = path
    self.done = done
    started = refreshes.now()
    if path.duration <= 0 {
      window.setFrame(path.to, display: true)
    }
    // The refreshes hold the motion until it stops.
    unfollow = refreshes.follow(window) { time in
      self.step(at: time)
    }
  }

  /// Leaves the window where it is, as it lands, closes or another move takes over, and tells done.
  func stop() {
    unfollow?()
    unfollow = nil
    let done = done
    self.done = nil
    done?()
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
