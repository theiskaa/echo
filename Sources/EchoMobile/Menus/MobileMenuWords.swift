import Foundation

/// The words of the menu bar's items that only iOS shows, which the bar's View menu shows too where there is no menu
/// bar.
nonisolated enum MobileMenuWords {
  static let showKeys = String(
    localized: "Show Keys",
    comment: "Menu bar's View, or Keys in the bar's View: shows the row of Esc, Tab, the modifiers and the arrows"
  )

  static let hideKeys = String(
    localized: "Hide Keys",
    comment: "Menu bar's View, or Keys in the bar's View: hides the row of Esc, Tab, the modifiers and the arrows"
  )

  static let keys = String(
    localized: "Keys",
    comment: "View in the bar: the menu that shows, hides or customizes the row of keys, and the on-screen keyboard"
  )

  static let pointWith = String(
    localized: "Point With",
    comment: "View in the bar, while controlling: the menu of how fingers point on the Mac, Trackpad or Touch"
  )

  static let trackpad = String(
    localized: "Trackpad",
    comment: "View in the bar, Point With: one finger moves a pointer, as on a laptop's trackpad"
  )

  static let touch = String(
    localized: "Touch",
    comment: "View in the bar, Point With: a tap clicks where it lands"
  )

  static let useTrackpad = String(
    localized: "Use Trackpad",
    comment: "Menu bar's View, or Actions, while controlling in Touch: one finger moves a pointer from now on"
  )

  static let useTouch = String(
    localized: "Use Touch",
    comment:
      "Menu bar's View, or Actions, while controlling in Trackpad: a tap clicks where it lands from now on"
  )

  static let gestures = String(
    localized: "Gestures",
    comment: "Menu bar: Help, lists the gestures that work on the Mac's picture"
  )
}
