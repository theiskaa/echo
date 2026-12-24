#if os(iOS)
  import EchoTestClock
  import EchoUI
  import Testing
  import UIKit

  @testable import EchoMobile

  @MainActor
  struct SwipeBackGuardTests {
    @Test("the guard keeps iOS's swipe back from beginning, and no other gesture, and nothing keeps the guard")
    func preventsTheSwipeBackAlone() throws {
      let guarding = SwipeBackGuard { _ in true }
      let navigation = UINavigationController(rootViewController: UIViewController())
      navigation.pushViewController(UIViewController(), animated: false)
      let other = UIPanGestureRecognizer()
      navigation.view.addGestureRecognizer(other)
      #expect(guarding.canPrevent(try #require(navigation.interactiveContentPopGestureRecognizer)))
      #expect(!guarding.canPrevent(other))
      #expect(!guarding.canBePrevented(by: other))
    }

    @Test("a stage has one guard on its window, made anew with the fingers' gestures, and none once it leaves")
    func onTheWindow() throws {
      try UIWindow.test { window in
        let guards = { window.gestureRecognizers?.filter { $0 is SwipeBackGuard } ?? [] }
        let stage = StageView(
          pane: StageSample.pane(pointing: .touch, shape: nil, device: .iPhone, clock: ManualClock())
        )
        window.addSubview(stage)
        #expect(guards().count == 1)
        let first = try #require(guards().first)
        stage.gestures.renewed()
        #expect(guards().count == 1)
        #expect(guards().first !== first)
        stage.removeFromSuperview()
        #expect(guards().isEmpty)
      }
    }
  }
#endif
