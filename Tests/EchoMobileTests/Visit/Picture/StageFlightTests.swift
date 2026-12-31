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
        let card = CGRect(x: 8, y: 118, width: 386, height: 241)
        flight.lays(UIView(frame: window.bounds), over: window)
        flight.flies(in: window, fills: true, reduced: false, from: card, to: window.bounds)
        #expect(!stage.scroller.clipsToBounds && stage.scroller.mask == nil)
        flight.ends()
        #expect(stage.scroller.clipsToBounds && stage.scroller.mask === mask)
        #expect(window.subviews.count == views)
      }
    }
  }
#endif
