import EchoLink
import EchoViewer
import Foundation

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

  /// Files that arrive on the disk: a folder for each visit in `arriving`, and once whole, saved in `saved`, in the
  /// folder for the Mac they came from.
  ///
  /// - Parameters:
  ///   - saved: Where whole files stay, the app's Documents, which the Files app shows as Echo's folder.
  ///   - arriving: Echo's own folder for what is still arriving, on the same disk, out of the Files app's sight.
  /// - Returns: The arrivals.
  static func disk(saving saved: URL, arrivingIn arriving: URL) -> MobileArrivals {
    MobileArrivals { mac in
      let visit = arriving.appending(path: UUID().uuidString, directoryHint: .isDirectory)
      let place = saved.appending(path: SavedFolder.named(mac), directoryHint: .isDirectory)
      return .disk(at: visit, keep: { SavedFolder.save($0, in: place) })
    }
  }
}
