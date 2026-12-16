import AppKit
import EchoLink
import EchoTestClock
import EchoUI
import SwiftUI
import Testing

@testable import EchoApp

@MainActor
struct WindowMotionTests {
  // The screen's refreshes, stepped by the test: each refresh's frame shows at the clock's time.
  @MainActor
  private final class Refreshes {
    private let clock = ManualClock()
    private let elapsed: @Sendable () -> Duration
    private var step: ((Duration) -> Void)?
    private(set) var following = false

    init() {
      elapsed = clock.elapsed()
    }

    var seam: ScreenRefreshes {
      ScreenRefreshes(now: elapsed) { _, step in
        self.step = step
        self.following = true
        return {
          self.step = nil
          self.following = false
        }
      }
    }

    // The time since the clock began, in seconds.
    var seconds: Double {
      elapsed() / .seconds(1)
    }

    // One refresh, `gap` after the last.
    func refresh(after gap: Duration) {
      clock.advance(by: gap)
      step?(elapsed())
    }
  }

  // A window that is never shown.
  private func window() -> NSWindow {
    let window = NSWindow(
      contentRect: NSRect(x: 200, y: 200, width: 900, height: 600),
      styleMask: [.titled, .resizable],
      backing: .buffered,
      defer: false
    )
    window.isReleasedWhenClosed = false
    return window
  }

  @Test("a window sliding to a new frame is never ahead of the sidebar's spring, and comes to rest exactly at it")
  func windowFollowsTheSpring() {
    let refreshes = Refreshes()
    let window = window()
    let from = window.frame
    var target = from
    target.size.width += 400
    var done = 0
    let motion = WindowMotion(
      window,
      along: .slide(from: from, to: target, still: false),
      refreshes: refreshes.seam
    ) { done += 1 }
    // A ProMotion screen's refreshes, one of them missed, then a 60 Hz screen's, until the spring settles and past.
    let gaps =
      Array(repeating: Duration.microseconds(8_333), count: 12) + [.microseconds(25_000)]
      + Array(repeating: .microseconds(16_667), count: 30)
    // How far ahead of the spring the window's edge stands at each refresh, in points.
    var ahead: [Double] = []
    for gap in gaps {
      refreshes.refresh(after: gap)
      guard refreshes.seconds < Motion.slideSpring.settlingDuration else {
        break
      }
      let spring = Motion.slideSpring.value(target: 1.0, time: refreshes.seconds)
      ahead.append((window.frame.width - from.width) - (target.width - from.width) * spring)
    }
    #expect(ahead.count > 20)
    // The window's frame stands on whole points, so its edge may round up to one point past the spring's.
    #expect(ahead.allSatisfy { $0 < 1 })
    #expect(window.frame == target)
    #expect(done == 1)
    #expect(!refreshes.following)
    motion.stop()
    #expect(done == 1)
    window.close()
  }

  @Test("with no time to take a window is at its frame at once, and is done on the next refresh, after the call")
  func atOnce() {
    let refreshes = Refreshes()
    let window = window()
    let target = window.frame.insetBy(dx: -20, dy: -20)
    var done = 0
    let motion = WindowMotion(
      window,
      along: .slide(from: window.frame, to: target, still: true),
      refreshes: refreshes.seam
    ) { done += 1 }
    #expect(window.frame == target)
    #expect(done == 0)
    refreshes.refresh(after: .microseconds(16_667))
    #expect(done == 1)
    #expect(!refreshes.following)
    motion.stop()
    window.close()
  }

  @Test("a motion stopped mid-way leaves the window where it is, is done once, and steps no more")
  func stopped() {
    let refreshes = Refreshes()
    let window = window()
    var target = window.frame
    target.size.width += 400
    var done = 0
    let motion = WindowMotion(
      window,
      along: .slide(from: window.frame, to: target, still: false),
      refreshes: refreshes.seam
    ) { done += 1 }
    refreshes.refresh(after: .microseconds(16_667))
    let midway = window.frame
    motion.stop()
    motion.stop()
    refreshes.refresh(after: .microseconds(16_667))
    #expect(window.frame == midway)
    #expect(midway != target)
    #expect(done == 1)
    #expect(!refreshes.following)
    window.close()
  }
}
