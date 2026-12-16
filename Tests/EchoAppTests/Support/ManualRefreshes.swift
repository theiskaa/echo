import AppKit
import EchoLink
import EchoTestClock

@testable import EchoApp

/// The screen's refreshes and the main thread's turns, stepped by the test: each refresh's frame shows at the clock's
/// time, which starts a day in, as a Mac's clock does, never at nothing.
@MainActor
final class ManualRefreshes {
  private let clock = ManualClock()
  private let elapsed: @Sendable () -> Duration
  private var step: (@MainActor @Sendable (Duration) -> Void)?
  private var turns: [@MainActor @Sendable () -> Void] = []
  /// How many motions follow the refreshes now.
  private(set) var following = 0

  init() {
    elapsed = clock.elapsed()
    clock.advance(by: .seconds(86_400))
  }

  /// The seam a window moves on.
  var seam: ScreenRefreshes {
    ScreenRefreshes(
      now: { [elapsed] in elapsed() },
      follow: { _, step in
        self.step = step
        self.following += 1
        return {
          self.step = nil
          self.following -= 1
        }
      },
      nextTurn: { work in
        self.turns.append(work)
      }
    )
  }

  /// The time now, in seconds.
  var seconds: Double {
    elapsed() / .seconds(1)
  }

  /// How many turns wait for the one under way to end.
  var waiting: Int {
    turns.count
  }

  /// One refresh, `gap` after the last.
  ///
  /// - Parameter gap: The time since the last.
  func refresh(after gap: Duration) {
    clock.advance(by: gap)
    step?(elapsed())
  }

  /// Ends the turn under way: what waited for it runs.
  func nextTurn() {
    let waiting = turns
    turns = []
    for work in waiting {
      work()
    }
  }
}
