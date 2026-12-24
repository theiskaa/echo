import Foundation

/// What each permission is for, in a line under it while it is off.
enum PermissionWords {
  static let othersControl = String(
    localized: "So your other devices can click and type here.",
    comment: "The introduction and the permission guide, under Accessibility while it is off: what it is for"
  )
  static let othersSee = String(
    localized: "So your other devices can see this screen.",
    comment: "The introduction and the permission guide, under Screen Recording while it is off: what it is for"
  )
  static let shortcutsGo = String(
    localized: "So ⌘Space and ⌘Tab go to your other Macs.",
    comment: "The introduction and the permission guide: what Accessibility is for on a Mac that isn't shared"
  )
}
