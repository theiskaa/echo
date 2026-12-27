import AppKit
import EchoFront
import Testing

@testable import EchoMac

/// How the Mac's zoom goes on as a pinch is let go or a zoom is asked while one settles: at the speed the picture
/// showed moving, its scale's and its offset's.
extension PicturePaneZoomTests {
  @Test("a pinch let go turning back from past the most lands by how fast the picture showed moving, not the fingers")
  func releaseByShownSpeed() throws {
    let pane = pane(reduceMotion: false)
    defer { pane.end() }
    let fit = try #require(pane.fitValue)
    let top = PictureZoom.top(fit: fit)
    pane.beginPinch(at: CGPoint(x: 400, y: 300), time: 0)
    pane.movePinch(top * 2 / fit - 1, time: 0.05)
    for step in 1...3 {
      pane.movePinch(-0.07, time: 0.2 + Double(step) / 100)
    }
    let reading = try #require(pane.zooms.pinch)
    let raw = reading.speed(liftedAt: 0.23)
    guard case .following(let pinch) = pane.zooms.phase else {
      Issue.record("no pinch under way")
      return
    }
    let shown = pinch.shown
    pane.endPinch(time: 0.23)
    let seen = PictureZoom.landing(shown, speed: PictureZoom.shownSpeed(raw, shown: shown, fit: fit), fit: fit)
    #expect(seen != PictureZoom.landing(shown, speed: raw, fit: fit))
    #expect(pane.zooms.settlesTo == seen)
  }

  @Test("a zoom asked while one settles goes on at the speed what shows moves, about another point all the same")
  func retargetKeepsDrift() throws {
    let pane = pane(reduceMotion: false)
    defer { pane.end() }
    pane.zoom(to: .zoomed(2), about: CGPoint(x: 100, y: 100))
    let now = CACurrentMediaTime()
    pane.stepSettle(at: now - 0.08, after: now - 0.08)
    pane.stepSettle(at: now, after: now - 1.0 / 60)
    guard case .settling(_, let first, let began?, _) = pane.zooms.phase else {
      Issue.record("no settle under way")
      return
    }
    pane.zoom(to: .zoomed(1.5), about: CGPoint(x: 900, y: 500))
    let asked = CACurrentMediaTime()
    guard case .settling(_, let next, _, _) = pane.zooms.phase else {
      Issue.record("no settle under way")
      return
    }
    let was = first.velocity(at: CGFloat(asked - began)).drift
    let goes = next.velocity(at: 0).drift
    #expect(hypot(was.x, was.y) > 100)
    #expect(hypot(goes.x - was.x, goes.y - was.y) < hypot(was.x, was.y) / 20)
  }
}
