import AppKit
import EchoUI
import SwiftUI
import Testing

@testable import EchoApp

@MainActor
struct WindowMotionTests {
  // A ProMotion screen's refreshes, one of them missed, then a 60 Hz screen's, until the spring settles and past.
  private static let gaps =
    Array(repeating: Duration.microseconds(8_333), count: 12) + [.microseconds(25_000)]
    + Array(repeating: .microseconds(16_667), count: 30)
  // The window's frame stands on whole points, so its edge may stand up to a point from the spring's.
  private static let rounding = 1.0

  @Test("a window sliding to a new frame is on the sidebar's spring at every refresh, and comes to rest exactly at it")
  func windowFollowsTheSpring() {
    let refreshes = ManualRefreshes()
    let window = MovingWindow()
    let from = window.frame
    var target = from
    target.size.width += 400
    var done = 0
    let start = refreshes.seconds
    let motion = WindowMotion(
      window,
      along: .slide(from: from, to: target, still: false),
      refreshes: refreshes.seam
    ) { done += 1 }
    // How far the window's edge stands from the spring's at each refresh, in points, and the widths it took on the way.
    var off: [Double] = []
    var widths: Set<CGFloat> = []
    for gap in Self.gaps {
      refreshes.refresh(after: gap)
      let time = refreshes.seconds - start
      guard time < Motion.slideSpring.settlingDuration else {
        break
      }
      let spring = Motion.slideSpring.value(target: 1.0, time: time)
      off.append(abs((window.frame.width - from.width) - (target.width - from.width) * spring))
      widths.insert(window.frame.width)
    }
    #expect(off.count > 20)
    #expect(off.allSatisfy { $0 <= Self.rounding })
    #expect(widths.filter { $0 > from.width && $0 < target.width }.count > 10)
    #expect(window.frame == target)
    #expect(done == 1)
    #expect(refreshes.following == 0)
    motion.stop()
    #expect(done == 1)
    window.close()
  }

  @Test("with no time to take a window is at its frame at once, set once, with no refresh, and done on the next turn")
  func atOnce() {
    let refreshes = ManualRefreshes()
    let window = MovingWindow()
    let target = window.frame.insetBy(dx: -20, dy: -20)
    var done = 0
    let motion = WindowMotion(
      window,
      along: .slide(from: window.frame, to: target, still: true),
      refreshes: refreshes.seam
    ) { done += 1 }
    #expect(window.frame == target)
    #expect(window.framesSet == 1)
    #expect(refreshes.following == 0)
    #expect(done == 0)
    refreshes.nextTurn()
    #expect(done == 1)
    motion.stop()
    #expect(done == 1)
    #expect(window.framesSet == 1)
    window.close()
  }

  @Test("a window going where it already is is given no frame, follows no refresh, and is done on the next turn")
  func nowhereToGo() {
    let refreshes = ManualRefreshes()
    let window = MovingWindow()
    var done = 0
    _ = WindowMotion(
      window,
      along: .slide(from: window.frame, to: window.frame, still: false),
      refreshes: refreshes.seam
    ) { done += 1 }
    #expect(window.framesSet == 0)
    #expect(refreshes.following == 0)
    refreshes.nextTurn()
    #expect(done == 1)
    window.close()
  }

  @Test("a motion stopped mid-way leaves the window where it is, is done once, and steps no more")
  func stopped() {
    let refreshes = ManualRefreshes()
    let window = MovingWindow()
    let from = window.frame
    var target = from
    target.size.width += 400
    var done = 0
    let motion = WindowMotion(
      window,
      along: .slide(from: from, to: target, still: false),
      refreshes: refreshes.seam
    ) { done += 1 }
    refreshes.refresh(after: .microseconds(16_667))
    let midway = window.frame
    motion.stop()
    motion.stop()
    refreshes.refresh(after: .microseconds(16_667))
    #expect(window.frame == midway)
    #expect(midway.width > from.width)
    #expect(midway.width < target.width)
    #expect(done == 1)
    #expect(refreshes.following == 0)
    window.close()
  }

  @Test("a motion finished mid-way puts the window at the frame it was going to, is done once, and steps no more")
  func finished() {
    let refreshes = ManualRefreshes()
    let window = MovingWindow()
    var target = window.frame
    target.size.width += 400
    var done = 0
    let motion = WindowMotion(
      window,
      along: .slide(from: window.frame, to: target, still: false),
      refreshes: refreshes.seam
    ) { done += 1 }
    refreshes.refresh(after: .microseconds(16_667))
    motion.finish()
    refreshes.refresh(after: .microseconds(16_667))
    #expect(window.frame == target)
    #expect(done == 1)
    #expect(refreshes.following == 0)
    window.close()
  }
}
