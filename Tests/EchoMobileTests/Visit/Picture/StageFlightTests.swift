#if os(iOS)
  import Testing
  import UIKit

  @testable import EchoMobile

  @MainActor
  struct StageFlightTests {
    @Test("a flight cut short leaves the picture cut to the glass, as it was, and nothing over the page")
    func endsClean() throws {
      try UIWindow.test { window in
        let page = UIViewController()
        window.rootViewController = page
        window.isHidden = false
        defer { window.isHidden = true }
        let stage = StageView(pane: nil)
        stage.frame = window.bounds
        page.view.addSubview(stage)
        window.layoutIfNeeded()
        let (mask, views) = (stage.scroller.mask, window.subviews.count)
        let flight = StageFlight()
        // Narrower than any device's glass, as a flight that doesn't grow cuts nothing free.
        let card = window.bounds.insetBy(dx: 8, dy: window.bounds.height / 3)
        flight.lays(UIView(frame: window.bounds), over: window)
        flight.flies(in: window, fills: true, reduced: false, from: card, to: window.bounds)
        #expect(!stage.scroller.clipsToBounds && stage.scroller.mask == nil)
        flight.ends()
        #expect(stage.scroller.clipsToBounds && stage.scroller.mask === mask)
        #expect(window.subviews.count == views)
      }
    }

    @Test("a flight turned round before it left starts where the picture still is, not where the page now has it")
    func turnsWhereSeen() throws {
      try UIWindow.test { plain in
        let window = DrawnWindow(windowScene: try #require(plain.windowScene))
        window.frame = plain.bounds
        let flight = StageFlight()
        let card = CGRect(x: 8, y: 118, width: 386, height: 241)
        flight.begins(in: window, fills: true, reduced: false, from: card) { window.bounds }
        flight.begins(in: window, fills: false, reduced: false, from: window.bounds) { card }
        #expect(flight.waitsAt == card)
        flight.ends()
        #expect(flight.waitsAt == nil)
      }
    }

    // A test's window is never drawn, so it has no snapshot of its own to give.
    private final class DrawnWindow: UIWindow {
      override func snapshotView(afterScreenUpdates afterUpdates: Bool) -> UIView? {
        UIView(frame: bounds)
      }
    }
  }
#endif
