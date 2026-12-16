import Foundation

extension MobileArrivals {
  /// The app's own: whole files saved in its Documents, which the Files app shows as Echo's folder, and what is still
  /// arriving in its temporary folder, which only Echo sees.
  static var live: MobileArrivals {
    .disk(saving: .documentsDirectory, arrivingIn: .temporaryDirectory.appending(path: "Arriving"))
  }
}
