import AppKit
import EchoUI
import SwiftUI
import Testing

@testable import EchoApp

@MainActor
struct WindowSliderTests {
  private static let frame = Duration.microseconds(16_667)

  // A slider over `window`, Reduce Motion as `reduced` says.
  private func slider(
    _ window: MovingWindow,
    _ refreshes: ManualRefreshes,
    reduced: @escaping @MainActor @Sendable () -> Bool = { false }
  ) -> WindowSlider {
    WindowSlider(window, refreshes: refreshes.seam, reduceMotion: reduced)
  }

  @Test("a newer slide takes over: the one before is done once, and only the newer one moves the window, to its frame")
  func takesOver() {
    let refreshes = ManualRefreshes()
    let window = MovingWindow()
    let slider = slider(window, refreshes)
    var wider = window.frame
    wider.size.width += 400
    var taller = window.frame
    taller.size.height += 200
    var done: [String] = []
    slider.move(to: wider) { done.append("wider") }
    refreshes.refresh(after: Self.frame)
    slider.move(to: taller) { done.append("taller") }
    #expect(done == ["wider"])
    #expect(refreshes.following == 1)
    for _ in 0..<60 {
      refreshes.refresh(after: Self.frame)
    }
    #expect(window.frame == taller)
    #expect(done == ["wider", "taller"])
    #expect(refreshes.following == 0)
    window.close()
  }

  @Test("a slide turned back half way keeps going the way it was before it turns, as the sidebar's spring does")
  func reversalKeepsSpeed() {
    let refreshes = ManualRefreshes()
    let window = MovingWindow()
    let slider = slider(window, refreshes)
    let from = window.frame
    var wider = from
    wider.size.width += 400
    slider.move(to: wider) {}
    for _ in 0..<6 {
      refreshes.refresh(after: Self.frame)
    }
    let turned = window.frame
    #expect(turned.width > from.width)
    #expect(turned.width < wider.width)
    slider.move(to: from) {}
    refreshes.refresh(after: Self.frame)
    #expect(window.frame.width > turned.width)
    for _ in 0..<90 {
      refreshes.refresh(after: Self.frame)
    }
    #expect(window.frame == from)
    #expect(refreshes.following == 0)
    window.close()
  }

  @Test("under Reduce Motion a slide is at its frame at once, set once, with no refresh, and done on the next turn")
  func reduced() {
    let refreshes = ManualRefreshes()
    let window = MovingWindow()
    let slider = slider(window, refreshes) { true }
    var wider = window.frame
    wider.size.width += 400
    var done = 0
    slider.move(to: wider) { done += 1 }
    #expect(window.frame == wider)
    #expect(window.framesSet == 1)
    #expect(refreshes.following == 0)
    #expect(done == 0)
    refreshes.nextTurn()
    #expect(done == 1)
    window.close()
  }

  @Test("let go as a resize or full screen takes the frame, a slide leaves the window where it is and is done once")
  func released() {
    let refreshes = ManualRefreshes()
    let window = MovingWindow()
    let slider = slider(window, refreshes)
    var wider = window.frame
    wider.size.width += 400
    var done = 0
    slider.move(to: wider) { done += 1 }
    refreshes.refresh(after: Self.frame)
    let midway = window.frame
    slider.release()
    refreshes.refresh(after: Self.frame)
    #expect(window.frame == midway)
    #expect(done == 1)
    #expect(refreshes.following == 0)
    window.close()
  }

  @Test("closing puts a slide at the frame it was going to, and a move after it is at once, following no refresh")
  func closing() {
    let refreshes = ManualRefreshes()
    let window = MovingWindow()
    let slider = slider(window, refreshes)
    let from = window.frame
    var wider = from
    wider.size.width += 400
    var done: [String] = []
    slider.move(to: wider) { done.append("grown") }
    refreshes.refresh(after: Self.frame)
    window.shown = false
    slider.finish()
    #expect(window.frame == wider)
    #expect(done == ["grown"])
    slider.move(to: from) { done.append("back") }
    #expect(window.frame == from)
    #expect(refreshes.following == 0)
    slider.finish()
    #expect(done == ["grown", "back"])
    refreshes.nextTurn()
    #expect(done == ["grown", "back"])
    window.close()
  }
}
