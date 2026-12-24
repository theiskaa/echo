#if os(iOS)
  import EchoFront
  import EchoTestClock
  import EchoUI
  import Testing
  import UIKit

  @testable import EchoMobile

  @MainActor
  struct SwipeBackKeeperTests {
    @Test("kept, the swipe back begins only with a page behind, and let go it has its own delegate again")
    func keepsAndGivesBack() throws {
      let navigation = UINavigationController(rootViewController: UIViewController())
      let swipe = try #require(navigation.interactiveContentPopGestureRecognizer)
      let own = try #require(swipe.delegate)
      let keeper = SwipeBackKeeper()
      keeper.keep(navigation)
      #expect(swipe.delegate === keeper)
      #expect(!keeper.gestureRecognizerShouldBegin(swipe))
      navigation.pushViewController(UIViewController(), animated: false)
      #expect(keeper.gestureRecognizerShouldBegin(swipe))
      keeper.keep(nil)
      #expect(swipe.delegate === own)
    }

    @Test("a keeper that goes while it keeps a swipe back gives it its own delegate")
    func goesWhileKeeping() throws {
      let navigation = UINavigationController(rootViewController: UIViewController())
      let swipe = try #require(navigation.interactiveContentPopGestureRecognizer)
      let own = try #require(swipe.delegate)
      do {
        let keeper = SwipeBackKeeper()
        keeper.keep(navigation)
        #expect(swipe.delegate === keeper)
      }
      #expect(swipe.delegate === own)
    }

    @Test("a stage that comes before the last one goes keeps the swipe back, and gives it its own delegate as it goes")
    func oneAfterAnother() throws {
      let navigation = UINavigationController(rootViewController: UIViewController())
      let swipe = try #require(navigation.interactiveContentPopGestureRecognizer)
      let own = try #require(swipe.delegate)
      let next = SwipeBackKeeper()
      do {
        let last = SwipeBackKeeper()
        last.keep(navigation)
        next.keep(navigation)
      }
      #expect(swipe.delegate === next)
      next.keep(nil)
      #expect(swipe.delegate === own)
    }

    @Test("the stage keeps the swipe back beside the rail, where the bar is hidden, and lets it go under the bar")
    func besideTheRail() throws {
      try UIWindow.test { window in
        let navigation = UINavigationController(rootViewController: UIViewController())
        let page = UIViewController()
        navigation.pushViewController(page, animated: false)
        window.rootViewController = navigation
        window.isHidden = false
        defer { window.isHidden = true }
        let swipe = try #require(navigation.interactiveContentPopGestureRecognizer)
        let own = try #require(swipe.delegate)
        let pane = StageSample.pane(pointing: .touch, shape: nil, device: .iPhone, clock: ManualClock())
        let room = CGSize(width: 760, height: 390)
        pane.room(PictureRoom(whole: room, rail: .leading))
        let stage = StageView(pane: pane)
        page.view.addSubview(stage)
        window.layoutIfNeeded()
        #expect(swipe.delegate is SwipeBackKeeper)
        pane.room(PictureRoom(whole: room))
        stage.update()
        #expect(swipe.delegate === own)
      }
    }
  }
#endif
