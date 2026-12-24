#if os(iOS)
  import Testing
  import UIKit

  @testable import EchoMobile

  extension UIWindow {
    // A workaround: a test's process has no app, so no scene is connected and none can be asked for. The one way to a
    // scene here is a window made without one, which UIKit puts in a scene of the screen's own; that way is deprecated
    // from iOS 26, for apps, which have scenes, so this one window is made as any object is, and kept for the
    // process, never let go. Each test's window is made in its scene the supported way.
    private static let anchor: UIWindow? = {
      let kind: NSObject.Type = UIWindow.self
      return kind.init() as? UIWindow
    }()

    /// Runs `body` with a window of its own, as large as the screen, in the screen's own scene, whose title is cleared
    /// first, as every test's window shares that scene. The body can't wait on anything, so the window is let go as
    /// it returns, on the main actor, with whatever the body made and put in it. Swift Testing lets go of a
    /// synchronous test's suite off the main thread, and a window or view let go there crashed UIKit at a later
    /// layout, so a test keeps no view in its suite.
    ///
    /// - Parameter body: What the test does with the window, without waiting.
    /// - Returns: What `body` returns.
    /// - Throws: What `body` throws, or an issue when there is no scene to make the window in.
    static func test<Result>(_ body: (UIWindow) throws -> Result) throws -> Result {
      try body(try alone())
    }

    /// The window ``test(_:)`` gives its body, for an async test that waits with it and lets go of it on the main
    /// actor.
    ///
    /// - Returns: The window.
    /// - Throws: An issue when there is no scene to make it in.
    static func alone() throws -> UIWindow {
      let scene = try #require(anchor?.windowScene)
      scene.title = nil
      let window = UIWindow(windowScene: scene)
      window.frame = scene.screen.bounds
      return window
    }

    func withStage<Result>(
      _ pane: StagePane,
      size: CGSize,
      _ body: (StageView) throws -> Result
    ) rethrows -> Result {
      let stage = StageView(pane: pane)
      stage.frame = CGRect(origin: .zero, size: size)
      addSubview(stage)
      isHidden = false
      defer { isHidden = true }
      return try body(stage)
    }
  }
#endif
