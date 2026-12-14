import AppKit
import EchoUI
import QuartzCore
import SwiftUI
import Testing

@testable import EchoApp

@MainActor
struct WindowSlideTests {
  // A window that is never shown: AppKit still moves its frame through the animator.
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

  @Test("the window's spring has the sidebar's mass, stiffness and damping, and lasts until it settles")
  func springIsTheSidebars() {
    let spring = CASpringAnimation.slide
    // Core Animation keeps them in single precision.
    #expect(abs(spring.mass / Motion.slideSpring.mass - 1) < 1e-6)
    #expect(abs(spring.stiffness / Motion.slideSpring.stiffness - 1) < 1e-6)
    #expect(abs(spring.damping / Motion.slideSpring.damping - 1) < 1e-6)
    #expect(spring.duration == Motion.slideSpring.settlingDuration)
  }

  @Test("a window sliding to a new frame is never ahead of the sidebar's spring, and comes to rest exactly at it")
  func windowFollowsTheSpring() {
    guard !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else {
      return
    }
    let window = window()
    let from = window.frame
    var target = from
    target.size.width += 400
    let start = CACurrentMediaTime()
    window.slide(to: target) {}
    var ahead: [Double] = []
    while CACurrentMediaTime() - start < Motion.slideSpring.settlingDuration + 0.2 {
      RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.008))
      let elapsed = CACurrentMediaTime() - start
      let progress = (window.frame.width - from.width) / (target.width - from.width)
      // Read after the frame, so the spring's own value is never behind the window's from the reading's lag.
      let spring = Motion.slideSpring.value(target: 1.0, time: elapsed)
      ahead.append(progress - spring)
    }
    #expect(window.frame == target)
    // An ease-out on the same duration runs up to 40% of the way ahead of the spring.
    #expect(ahead.allSatisfy { $0 < 0.08 })
    window.close()
  }

  @Test("after a slide the window's other moves keep their own curves")
  func otherMovesKeepTheirCurves() {
    let window = window()
    window.slide(to: window.frame.insetBy(dx: -20, dy: -20)) {}
    #expect(window.animations["frame"] == nil)
    window.close()
  }
}
