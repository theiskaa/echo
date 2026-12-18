import EchoLink
import Foundation

extension MobileArrivals {
  /// The app's own: whole files saved in its Documents, which the Files app shows as Echo's folder, and what is still
  /// arriving in its temporary folder, which only Echo sees.
  static var live: MobileArrivals {
    .disk(saving: .documentsDirectory, arrivingIn: .temporaryDirectory.appending(path: "Arriving"))
  }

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
