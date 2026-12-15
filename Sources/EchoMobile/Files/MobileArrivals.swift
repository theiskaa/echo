import EchoLink
import EchoViewer

/// Where what is brought from a Mac goes on this device. A picture copied there comes by itself after a let go, onto
/// this device's clipboard, which ``MobileClipboard`` writes as a PNG. Files wait for the person to ask, and have no
/// folder here yet: asking for them is refused, and nothing is written.
enum MobileArrivals {
  /// What comes by itself: a picture alone.
  static let alone = BringAlone.picture

  /// The folder one visit's brought files arrive in.
  ///
  /// - Returns: None yet, which refuses every transfer.
  static func folder() -> ArrivalFolder {
    .refusing
  }
}
