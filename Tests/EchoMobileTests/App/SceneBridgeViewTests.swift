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
    private let window: UIWindow
    private let scene: UIWindowScene
    private let view: SceneBridgeView
    // How tall a letters keyboard is here, and how long it takes to come up or go.
    private let letters: CGFloat = 300
    private let seconds = 0.25
    // The view joins its window in each test, not before: every one in a window hears any test's keyboard.

    init() throws {
      window = try .test()
      scene = try #require(window.windowScene)
      view = SceneBridgeView(
        title: "Studio",
        fills: fills.record,
        phase: phases.record,
        keyboard: { [rooms] in rooms.record(Room(height: $0, seconds: $1)) },
        hardwareKeyboard: keyboards.record
      )
    }

    // A keyboard that tall, across the screen's foot.
    private func atFoot(_ height: CGFloat) -> CGRect {
      let screen = scene.screen.bounds
      return CGRect(x: screen.minX, y: screen.maxY - height, width: screen.width, height: height)
    }

    // The system says a keyboard is changing, as it tells every app in sight of one.
    private func keyboard(_ name: Notification.Name, ends frame: CGRect, isLocal: Bool = true, on screen: UIScreen?) {
      let info: [AnyHashable: Any] = [
        UIResponder.keyboardFrameEndUserInfoKey: NSValue(cgRect: frame),
        UIResponder.keyboardIsLocalUserInfoKey: isLocal,
        UIResponder.keyboardAnimationDurationUserInfoKey: seconds,
      ]
      NotificationCenter.default.post(name: name, object: screen, userInfo: info)
    }

    @Test("joining a window it gives the scene its title and says the scene's phase, once however often it joins")
    func joins() throws {
      window.addSubview(view)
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
      window.addSubview(view)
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
    func otherScene() {
      window.addSubview(view)
      let before = phases.all
      NotificationCenter.default.post(name: UIScene.didEnterBackgroundNotification, object: NSObject())
      #expect(phases.all == before)
    }

    @Test("a window as large as its screen fills it and a smaller one doesn't, each said once")
    func fillsScreen() {
      window.addSubview(view)
      window.frame = scene.screen.bounds
      view.setNeedsLayout()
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
    func keyboardRoom() {
      window.addSubview(view)
      window.frame = scene.screen.bounds
      keyboard(UIResponder.keyboardWillChangeFrameNotification, ends: atFoot(letters), on: scene.screen)
      #expect(rooms.all == [Room(height: letters, seconds: seconds)])
      keyboard(UIResponder.keyboardWillHideNotification, ends: atFoot(letters), on: scene.screen)
      #expect(rooms.all.last == Room(height: .zero, seconds: seconds))
    }

    @Test("another app's keyboard takes no room and says nothing of a hardware keyboard")
    func otherAppsKeyboard() {
      window.addSubview(view)
      window.frame = scene.screen.bounds
      keyboard(UIResponder.keyboardWillChangeFrameNotification, ends: atFoot(letters), isLocal: false, on: scene.screen)
      #expect(rooms.all.isEmpty)
      #expect(keyboards.all.isEmpty)
    }

    @Test("as the window's room changes the keyboard's room is worked out again, at once")
    func roomFollowsWindow() {
      window.addSubview(view)
      window.frame = scene.screen.bounds
      keyboard(UIResponder.keyboardWillChangeFrameNotification, ends: atFoot(letters), on: scene.screen)
      window.frame.size.height -= letters
      view.setNeedsLayout()
      view.layoutIfNeeded()
      #expect(rooms.all.last == Room(height: .zero, seconds: .zero))
    }

    @Test("the bar a hardware keyboard leaves says one is attached, and a letters keyboard that none is")
    func hardwareKeyboard() {
      window.addSubview(view)
      keyboard(UIResponder.keyboardWillChangeFrameNotification, ends: atFoot(KeyboardShown.barMost), on: scene.screen)
      keyboard(UIResponder.keyboardWillChangeFrameNotification, ends: atFoot(letters), on: scene.screen)
      keyboard(UIResponder.keyboardWillHideNotification, ends: atFoot(letters), on: scene.screen)
      #expect(keyboards.all == [true, false])
    }
  }
#endif
