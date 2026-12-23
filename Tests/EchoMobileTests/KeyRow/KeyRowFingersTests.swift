#if os(iOS)
  import Foundation
  import Testing
  import UIKit
  import UIKit.UIGestureRecognizerSubclass

  @testable import EchoMobile
  @testable import EchoUI

  @MainActor
  struct KeyRowFingersTests {
    @Test("iOS's swipe back alone takes a finger from a key, which comes up as cancelled")
    func swipeBackTakes() throws {
      let navigation = UINavigationController(rootViewController: UIViewController())
      navigation.pushViewController(UIViewController(), animated: false)
      let swipe = try #require(navigation.interactiveContentPopGestureRecognizer)
      try UIWindow.test { window in
        let page = UIViewController()
        window.rootViewController = page
        let feed = KeyRowPressFeed()
        var told: [KeyRowPressChange] = []
        feed.show(UUID(), at: CGRect(x: 0, y: 0, width: 44, height: 44), takesBack: false) { told.append($0) }
        let fingers = KeyRowFingers(feed: feed)
        window.addGestureRecognizer(fingers)
        #expect(fingers.canBePrevented(by: swipe))
        #expect(!fingers.canBePrevented(by: UIPanGestureRecognizer()))
        let finger = KeyTouch(on: page.view)
        fingers.touchesBegan([finger], with: StubTouchEvent([finger]))
        #expect(told == [.landed(KeyTouch.place)])
        fingers.reset()
        #expect(told == [.landed(KeyTouch.place), .taken])
      }
    }

    // A finger on the page, over the key at its corner.
    private final class KeyTouch: UITouch {
      static let place = CGPoint(x: 10, y: 10)
      private let page: UIView

      init(on page: UIView) {
        self.page = page
        super.init()
      }

      override var view: UIView? {
        page
      }

      override func location(in view: UIView?) -> CGPoint {
        Self.place
      }
    }
  }
#endif
