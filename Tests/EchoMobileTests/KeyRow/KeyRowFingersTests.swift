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
        var told: [KeyRowPressChange] = []
        let fingers = watch(window) { told.append($0) }
        #expect(fingers.canBePrevented(by: swipe))
        #expect(!fingers.canBePrevented(by: UIPanGestureRecognizer()))
        let finger = KeyTouch(on: window.rootViewController?.view)
        fingers.touchesBegan([finger], with: StubTouchEvent([finger]))
        #expect(told == [.landed(KeyTouch.place)])
        fingers.reset()
        #expect(told == [.landed(KeyTouch.place), .taken])
      }
    }

    @Test("a second finger, which iOS names no view for, presses its key too, but none under a sheet")
    func secondFinger() throws {
      try UIWindow.test { window in
        var told: [KeyRowPressChange] = []
        let fingers = watch(window) { told.append($0) }
        window.isHidden = false
        defer { window.isHidden = true }
        let finger = KeyTouch(on: nil)
        fingers.touchesBegan([finger], with: StubTouchEvent([finger]))
        #expect(told == [.landed(KeyTouch.place)])
        fingers.touchesEnded([finger], with: StubTouchEvent([finger]))
        window.addSubview(UIView(frame: window.bounds))
        let onSheet = KeyTouch(on: nil)
        fingers.touchesBegan([onSheet], with: StubTouchEvent([onSheet]))
        #expect(told == [.landed(KeyTouch.place), .lifted])
      }
    }

    // The watch on a window whose page has one key at its corner.
    private func watch(_ window: UIWindow, tell: @escaping (KeyRowPressChange) -> Void) -> KeyRowFingers {
      window.rootViewController = UIViewController()
      let feed = KeyRowPressFeed()
      feed.show(UUID(), in: .row, at: CGRect(x: 0, y: 0, width: 44, height: 44), takesBack: false, tell: tell)
      let fingers = KeyRowFingers(feed: feed)
      window.addGestureRecognizer(fingers)
      return fingers
    }

    // A finger over the key at the page's corner, on the view iOS names for it.
    private final class KeyTouch: UITouch {
      static let place = CGPoint(x: 10, y: 10)
      private let named: UIView?

      init(on named: UIView?) {
        self.named = named
        super.init()
      }

      override var view: UIView? {
        named
      }

      override func location(in view: UIView?) -> CGPoint {
        Self.place
      }
    }
  }
#endif
