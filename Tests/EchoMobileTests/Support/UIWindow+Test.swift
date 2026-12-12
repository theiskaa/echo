#if os(iOS)
  import Testing
  import UIKit

  extension UIWindow {
    /// A window as large as the simulator's screen, in the screen's own scene.
    ///
    /// - Returns: The window, not yet shown.
    static func test() throws -> UIWindow {
      // A workaround: a test's process has no app, so no scene to make a window in, and UIKit gives a window made
      // with none the screen's own. Making one that way is deprecated from iOS 26, for apps, which have scenes; so it
      // is made as any object is.
      let kind: NSObject.Type = UIWindow.self
      return try #require(kind.init() as? UIWindow)
    }
  }
#endif
