#if os(iOS)
  import Testing
  import UIKit

  extension UIWindow {
    // A workaround, twice. A test's process has no app, so no scene to make a window in, and UIKit gives a window made
    // with none the screen's own; making one that way is deprecated from iOS 26, for apps, which have scenes, so it is
    // made as any object is. And it is made once and kept: with a window for each test, let go as the test ended,
    // UIKit crashed at a later layout in 4 runs of 7 with one test at a time.
    private static let kept: UIWindow? = {
      let kind: NSObject.Type = UIWindow.self
      return kind.init() as? UIWindow
    }()

    /// The tests' one window, in the screen's own scene, as each test finds it: empty, and as large as the screen. A
    /// test uses it without waiting on anything, so no other test's views join it meanwhile.
    ///
    /// - Returns: The window, not shown.
    static func test() throws -> UIWindow {
      let window = try #require(kept)
      for view in window.subviews {
        view.removeFromSuperview()
      }
      window.frame = try #require(window.windowScene).screen.bounds
      return window
    }
  }
#endif
