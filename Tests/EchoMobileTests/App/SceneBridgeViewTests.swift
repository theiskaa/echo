#if os(iOS)
  import EchoTestSupport
  import EchoUI
  import SwiftUI
  import Testing
  import UIKit

  @testable import EchoMobile

  @MainActor
  struct SceneBridgeViewTests {
    private struct Room: Equatable {
      let height: CGFloat
      let duration: Double
      let animation: Animation?
    }

    private let fills = Recorder<Bool>()
    private let phases = Recorder<ScenePhase>()
    private let rooms = Recorder<Room>()
    private let keyboards = Recorder<Bool>()
    private let floats = Recorder<CGRect?>()
    // How tall a letters keyboard is here, how long it takes to come up or go, and on the keyboard's own curve, the one
    // UIKit gives no name.
    private let letters: CGFloat = 300
    private let seconds = 0.25
    private let curve = 7

    // The view, titled `title`, joins a window of the test's own, as large as its screen, for `body`; all are let go
    // as it returns.
    private func joined(
      title: String = "Studio",
      _ body: (SceneBridgeView, UIWindow, UIWindowScene) throws -> Void
    ) throws {
      try UIWindow.test { window in
        let view = bridge(title: title)
        window.addSubview(view)
        try body(view, window, try #require(window.windowScene))
      }
    }

    private func bridge(title: String = "Studio") -> SceneBridgeView {
      SceneBridgeView(
        title: title,
        fills: fills.record,
        phase: phases.record,
        keyboard: { [rooms] in rooms.record(Room(height: $0, duration: $1, animation: $2)) },
        hardwareKeyboard: keyboards.record,
        floating: floats.record
      )
    }

    // The system says a keyboard that tall is changing across the foot of the screen, as it tells every app in sight
    // of one.
    private func keyboard(
      _ name: Notification.Name,
      tall height: CGFloat,
      isLocal: Bool = true,
      on screen: UIScreen
    ) {
      let bounds = screen.bounds
      let frame = CGRect(x: bounds.minX, y: bounds.maxY - height, width: bounds.width, height: height)
      let info: [AnyHashable: Any] = [
        UIResponder.keyboardFrameEndUserInfoKey: NSValue(cgRect: frame),
        UIResponder.keyboardIsLocalUserInfoKey: isLocal,
        UIResponder.keyboardAnimationDurationUserInfoKey: seconds,
        UIResponder.keyboardAnimationCurveUserInfoKey: curve,
      ]
      NotificationCenter.default.post(name: name, object: screen, userInfo: info)
    }

    @Test("joining a window it gives the scene its title and says the scene's phase, once however often it joins")
    func joins() throws {
      try joined(title: "Kitchen") { view, window, scene in
        try #require(scene.activationState == .foregroundActive)
        #expect(scene.title == "Kitchen")
        #expect(phases.all == [.active])
        view.removeFromSuperview()
        window.addSubview(view)
        #expect(phases.all == [.active])
        view.title = nil
        #expect(scene.title == "")
      }
    }

    @Test("leaving the foreground and on the way back the scene is inactive, in the background between")
    func phasesFollow() throws {
      try joined { _, _, scene in
        try #require(scene.activationState == .foregroundActive)
        let names = [
          UIScene.willDeactivateNotification, UIScene.didEnterBackgroundNotification,
          UIScene.willEnterForegroundNotification, UIScene.didActivateNotification,
        ]
        for name in names {
          NotificationCenter.default.post(name: name, object: scene)
        }
        #expect(phases.all == [.active, .inactive, .background, .inactive, .active])
      }
    }

    @Test("what another scene does is not this window's phase")
    func otherScene() throws {
      try joined { _, _, _ in
        let before = phases.all
        NotificationCenter.default.post(name: UIScene.didEnterBackgroundNotification, object: NSObject())
        #expect(phases.all == before)
      }
    }

    @Test("a window as large as its screen fills it and a smaller one doesn't, each said once")
    func fillsScreen() throws {
      try joined { view, window, _ in
        view.layoutIfNeeded()
        view.setNeedsLayout()
        view.layoutIfNeeded()
        #expect(fills.all == [true])
        window.frame.size.width /= 2
        view.setNeedsLayout()
        view.layoutIfNeeded()
        #expect(fills.all == [true, false])
      }
    }

    @Test("Echo's keyboard takes its height of the window and gives it back, each on the keyboard's own time and curve")
    func keyboardRoom() throws {
      try joined { _, _, scene in
        let moves = Motion.keyboard(duration: seconds, curve: curve)
        keyboard(UIResponder.keyboardWillChangeFrameNotification, tall: letters, on: scene.screen)
        #expect(rooms.all == [Room(height: letters, duration: seconds, animation: moves)])
        keyboard(UIResponder.keyboardWillHideNotification, tall: letters, on: scene.screen)
        #expect(rooms.all.last == Room(height: .zero, duration: seconds, animation: moves))
      }
    }

    @Test(
      "the keyboard's room stays till the page it is on has slid away, and goes at once as another comes in over it",
      .timeLimit(.minutes(1)),
      arguments: [true, false]
    )
    func roomAsPageSlides(leaves: Bool) async throws {
      let window = try UIWindow.alone()
      let view = bridge()
      window.addSubview(view)
      let navigation = UINavigationController(rootViewController: UIViewController())
      navigation.pushViewController(UIViewController(), animated: false)
      window.rootViewController = navigation
      window.isHidden = false
      defer { window.isHidden = true }
      window.layoutIfNeeded()
      let screen = try #require(window.windowScene).screen
      keyboard(UIResponder.keyboardWillChangeFrameNotification, tall: letters, on: screen)
      if leaves {
        navigation.popViewController(animated: true)
      } else {
        navigation.pushViewController(UIViewController(), animated: true)
      }
      keyboard(UIResponder.keyboardWillHideNotification, tall: letters, on: screen)
      #expect(rooms.all.map(\.height) == (leaves ? [letters] : [letters, .zero]))
      let slide = try #require(navigation.transitionCoordinator)
      await withCheckedContinuation { ended in
        slide.animate(alongsideTransition: nil) { _ in ended.resume() }
      }
      view.layoutIfNeeded()
      #expect(rooms.all.map(\.height) == [letters, .zero])
    }

    @Test("another app's keyboard takes no room and says nothing of a hardware keyboard")
    func otherAppsKeyboard() throws {
      try joined { _, _, scene in
        keyboard(UIResponder.keyboardWillChangeFrameNotification, tall: letters, isLocal: false, on: scene.screen)
        #expect(rooms.all.isEmpty)
        #expect(keyboards.all.isEmpty)
      }
    }

    @Test("Echo's keyboard floating is told where it stands each time it moves, at the same height, and gone docked")
    func floatingKeyboard() throws {
      try joined { _, window, scene in
        // Inside the window at any screen's size, a phone's as an iPad's.
        let bounds = scene.screen.bounds
        let first = CGRect(x: bounds.minX + bounds.width / 8, y: 200, width: bounds.width / 2, height: 260)
        let moved = first.offsetBy(dx: bounds.width / 4, dy: 40)
        floating(first, on: scene.screen)
        floating(moved, on: scene.screen)
        keyboard(UIResponder.keyboardWillChangeFrameNotification, tall: letters, on: scene.screen)
        let expected = [first, moved].map { window.convert($0, from: scene.screen.coordinateSpace) }
        #expect(floats.all == expected + [nil])
        let moves = Motion.keyboard(duration: seconds, curve: curve)
        #expect(rooms.all == [Room(height: letters, duration: seconds, animation: moves)])
      }
    }

    @Test("Echo's keyboard floating past the window's side is told only where it stands over the window")
    func floatingPastSide() throws {
      try joined { _, window, scene in
        let bounds = scene.screen.bounds
        let past = CGRect(x: bounds.maxX - bounds.width / 4, y: 200, width: bounds.width / 2, height: 260)
        floating(past, on: scene.screen)
        let over = window.convert(past, from: scene.screen.coordinateSpace)
          .intersection(window.bounds)
        #expect(floats.all == [over])
        #expect(over.width == bounds.width / 4)
      }
    }

    // The system says Echo's keyboard floats at `frame` on the screen.
    private func floating(_ frame: CGRect, on screen: UIScreen) {
      let info: [AnyHashable: Any] = [
        UIResponder.keyboardFrameEndUserInfoKey: NSValue(cgRect: frame),
        UIResponder.keyboardIsLocalUserInfoKey: true,
        UIResponder.keyboardAnimationDurationUserInfoKey: seconds,
      ]
      let name = UIResponder.keyboardWillChangeFrameNotification
      NotificationCenter.default.post(name: name, object: screen, userInfo: info)
    }

    @Test("as the window's room changes the keyboard's room is worked out again, at once")
    func roomFollowsWindow() throws {
      try joined { view, window, scene in
        keyboard(UIResponder.keyboardWillChangeFrameNotification, tall: letters, on: scene.screen)
        window.frame.size.height -= letters
        view.setNeedsLayout()
        view.layoutIfNeeded()
        #expect(rooms.all.last == Room(height: .zero, duration: .zero, animation: nil))
      }
    }

    @Test("the bar a hardware keyboard leaves says one is attached, and a letters keyboard that none is")
    func hardwareKeyboard() throws {
      try joined { _, _, scene in
        keyboard(UIResponder.keyboardWillChangeFrameNotification, tall: KeyboardShown.barMost, on: scene.screen)
        keyboard(UIResponder.keyboardWillChangeFrameNotification, tall: letters, on: scene.screen)
        keyboard(UIResponder.keyboardWillHideNotification, tall: letters, on: scene.screen)
        #expect(keyboards.all == [true, false])
      }
    }
  }
#endif
