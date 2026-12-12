#if os(iOS)
  import EchoTestSupport
  import SwiftUI
  import Testing
  import UIKit

  @testable import EchoMobile

  @MainActor
  struct SceneBridgeViewTests {
    private struct Room: Equatable {
      let height: CGFloat
      let seconds: Double
    }

    private let fills = Recorder<Bool>()
    private let phases = Recorder<ScenePhase>()
    private let rooms = Recorder<Room>()
    private let keyboards = Recorder<Bool>()
    private let view: SceneBridgeView
    // How tall a letters keyboard is here, and how long it takes to come up or go.
    private let letters: CGFloat = 300
    private let seconds = 0.25

    init() {
      view = SceneBridgeView(
        title: "Studio",
        fills: fills.record,
        phase: phases.record,
        keyboard: { [rooms] in rooms.record(Room(height: $0, seconds: $1)) },
        hardwareKeyboard: keyboards.record
      )
    }

    // The view joins the tests' window, which is as large as its screen. Within a test, not before: every such view
    // in the window hears the keyboard any test says is changing.
    private func joined() throws -> (window: UIWindow, scene: UIWindowScene) {
      let window = try UIWindow.test()
      window.addSubview(view)
      return (window, try #require(window.windowScene))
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
      ]
      NotificationCenter.default.post(name: name, object: screen, userInfo: info)
    }

    @Test("joining a window it gives the scene its title and says the scene's phase, once however often it joins")
    func joins() throws {
      let (window, scene) = try joined()
      try #require(scene.activationState == .foregroundActive)
      #expect(scene.title == "Studio")
      #expect(phases.all == [.active])
      view.removeFromSuperview()
      window.addSubview(view)
      #expect(phases.all == [.active])
      view.title = nil
      #expect(scene.title == "")
    }

    @Test("leaving the foreground and on the way back the scene is inactive, in the background between")
    func phasesFollow() throws {
      let scene = try joined().scene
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

    @Test("what another scene does is not this window's phase")
    func otherScene() throws {
      _ = try joined()
      let before = phases.all
      NotificationCenter.default.post(name: UIScene.didEnterBackgroundNotification, object: NSObject())
      #expect(phases.all == before)
    }

    @Test("a window as large as its screen fills it and a smaller one doesn't, each said once")
    func fillsScreen() throws {
      let window = try joined().window
      view.layoutIfNeeded()
      view.setNeedsLayout()
      view.layoutIfNeeded()
      #expect(fills.all == [true])
      window.frame.size.width /= 2
      view.setNeedsLayout()
      view.layoutIfNeeded()
      #expect(fills.all == [true, false])
    }

    @Test("Echo's keyboard across the screen's foot takes its height of the window, and gives it back as it goes")
    func keyboardRoom() throws {
      let screen = try joined().scene.screen
      keyboard(UIResponder.keyboardWillChangeFrameNotification, tall: letters, on: screen)
      #expect(rooms.all == [Room(height: letters, seconds: seconds)])
      keyboard(UIResponder.keyboardWillHideNotification, tall: letters, on: screen)
      #expect(rooms.all.last == Room(height: .zero, seconds: seconds))
    }

    @Test("another app's keyboard takes no room and says nothing of a hardware keyboard")
    func otherAppsKeyboard() throws {
      let screen = try joined().scene.screen
      keyboard(UIResponder.keyboardWillChangeFrameNotification, tall: letters, isLocal: false, on: screen)
      #expect(rooms.all.isEmpty)
      #expect(keyboards.all.isEmpty)
    }

    @Test("as the window's room changes the keyboard's room is worked out again, at once")
    func roomFollowsWindow() throws {
      let (window, scene) = try joined()
      keyboard(UIResponder.keyboardWillChangeFrameNotification, tall: letters, on: scene.screen)
      window.frame.size.height -= letters
      view.setNeedsLayout()
      view.layoutIfNeeded()
      #expect(rooms.all.last == Room(height: .zero, seconds: .zero))
    }

    @Test("the bar a hardware keyboard leaves says one is attached, and a letters keyboard that none is")
    func hardwareKeyboard() throws {
      let screen = try joined().scene.screen
      keyboard(UIResponder.keyboardWillChangeFrameNotification, tall: KeyboardShown.barMost, on: screen)
      keyboard(UIResponder.keyboardWillChangeFrameNotification, tall: letters, on: screen)
      keyboard(UIResponder.keyboardWillHideNotification, tall: letters, on: screen)
      #expect(keyboards.all == [true, false])
    }
  }
#endif
