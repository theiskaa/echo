import AppKit
import QuartzCore

extension ScreenRefreshes {
  /// The screen's own refreshes, from a display link of the window's, timed on Core Animation's clock.
  static var live: ScreenRefreshes {
    ScreenRefreshes(
      now: { .seconds(CACurrentMediaTime()) },
      follow: { window, step in
        let link = window.displayLink(target: RefreshTarget(step), selector: #selector(RefreshTarget.refresh(_:)))
        link.add(to: .main, forMode: .common)
        return { link.invalidate() }
      },
      nextTurn: { work in
        // Unstructured: the work waits for the turn under way to end; it is the main actor's next.
        Task { @MainActor in
          work()
        }
      }
    )
  }
}
