import EchoUI

/// What the picture's room lays out by through a reconnect: the visit's chrome while its picture is live, or while it
/// says why it shows none, and otherwise the last that did. So a link that drops and comes back, once or many times in
/// a few seconds, moves nothing in the room: not the keys row's place, the watching bar in it or what stands under the
/// picture, while the picture waits paused or for its first frame again. Only a visit that ends, or a picture that
/// stops for a reason the window names, changes it. Pure.
nonisolated enum SettledChrome {
  /// Whether `chrome` settles the room: a live picture, or a message saying why there is none.
  ///
  /// - Parameter chrome: The visit's chrome as it is drawn now.
  /// - Returns: Whether it does.
  static func settles(_ chrome: ViewerChromeState) -> Bool {
    chrome.hasPicture && !chrome.dimmed || chrome.message != nil
  }

  /// The chrome the room lays out by now.
  ///
  /// - Parameters:
  ///   - now: The visit's chrome as it is drawn now; nil with no visit.
  ///   - settled: The last chrome that settled the room in the visit (``settles(_:)``); nil before any did.
  /// - Returns: `now` where it settles the room or none did yet, else `settled`; nil with no visit.
  static func room(_ now: ViewerChromeState?, settled: ViewerChromeState?) -> ViewerChromeState? {
    guard let now, !settles(now) else {
      return now
    }
    return settled ?? now
  }
}
