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

    @Test("the watch is made anew each time every finger lifted, as iOS waits on one never over, not while one is down")
    func madeAnew() async throws {
      let window = try UIWindow.alone()
      let host = KeyRowFingersHost(feed: KeyRowPressFeed())
      window.addSubview(host)
      let watches = { window.gestureRecognizers?.compactMap { $0 as? KeyRowFingers } ?? [] }
      let first = try #require(watches().first)
      let lifted = KeyTouch(on: nil, phase: .ended)
      first.touchesEnded([lifted], with: StubTouchEvent([lifted, KeyTouch(on: nil)]))
      await MainActor.turn()
      #expect(watches() == [first])
      first.touchesEnded([lifted], with: StubTouchEvent([lifted]))
      await MainActor.turn()
      let second = try #require(watches().first)
      #expect(watches().count == 1)
      #expect(second !== first)
      second.touchesEnded([lifted], with: StubTouchEvent([lifted]))
      await MainActor.turn()
      #expect(watches().count == 1)
      #expect(watches().first !== second)
    }

    @Test("a finger iOS lost lets its key go as the next one lands or lifts, and no longer holds the watch")
    func lostFinger() throws {
      try UIWindow.test { window in
        var told: [KeyRowPressChange] = []
        let fingers = watch(window) { told.append($0) }
        let lost = KeyTouch(on: window.rootViewController?.view)
        fingers.touchesBegan([lost], with: StubTouchEvent([lost]))
        #expect(fingers.holdsKey)
        let next = KeyTouch(on: nil, phase: .ended)
        fingers.touchesEnded([next], with: StubTouchEvent([next]))
        #expect(told == [.landed(KeyTouch.place), .taken])
        #expect(!fingers.holdsKey)
        let again = KeyTouch(on: window.rootViewController?.view)
        fingers.touchesBegan([again], with: StubTouchEvent([again]))
        #expect(told == [.landed(KeyTouch.place), .taken, .landed(KeyTouch.place)])
      }
    }

    @Test("a key held as the watch is to be made anew stays held, by the same watch")
    func heldKeyKeepsWatch() throws {
      try UIWindow.test { window in
        window.rootViewController = UIViewController()
        var told: [KeyRowPressChange] = []
        let feed = KeyRowPressFeed()
        let place = CGRect(x: 0, y: 0, width: 44, height: 44)
        feed.show(UUID(), in: .row, at: place, takesBack: false) { told.append($0) }
        let host = KeyRowFingersHost(feed: feed)
        window.addSubview(host)
        let watch = try #require(window.gestureRecognizers?.compactMap { $0 as? KeyRowFingers }.first)
        let finger = KeyTouch(on: window.rootViewController?.view)
        watch.touchesBegan([finger], with: StubTouchEvent([finger]))
        host.renew()
        #expect(watch.view === window)
        #expect(told == [.landed(KeyTouch.place)])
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
      private let now: UITouch.Phase

      init(on named: UIView?, phase: UITouch.Phase = .began) {
        self.named = named
        now = phase
        super.init()
      }

      override var phase: UITouch.Phase {
        now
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
