import EchoLink
import EchoViewer

/// Where what is brought from a Mac goes on this device. A picture copied there, or one picture file copied in Finder,
/// comes by itself after a let go, onto this device's clipboard, which ``MobileClipboard`` writes as a PNG. Other files
/// wait for the person to ask, then arrive in a folder of Echo's own, out of the Files app's sight, and once whole are
/// saved in the folder the Files app shows as Echo's, in one named for the Mac they came from (``SavedFolder``), where
/// they stay until the person deletes them. The room left is read before any are taken; what is cut or cancelled while
/// it arrives leaves nothing behind, as the visit's arriving folder goes with the visit.
struct MobileArrivals: Sendable {
  /// What comes by itself: a picture, or one picture file as one.
  static let alone = BringAlone.picture
  /// Nowhere to arrive: every transfer is refused, and nothing is written.
  static let refusing = MobileArrivals { _ in .refusing }

  /// The folder one visit's brought files arrive in, given the name of the Mac they come from.
  var folder: @MainActor @Sendable (_ mac: String) -> ArrivalFolder
}
