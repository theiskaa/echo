import Foundation

/// The words of the menu bar's items that only iOS shows, which the bar's View menu shows too where there is no menu
/// bar.
nonisolated enum MobileMenuWords {
  static func switchApps(_ name: String) -> String {
    String(
      localized: "Switch Apps on \(name)",
      comment: "Menu bar, or View in the bar: the Mac's menu, sends ⌘Tab; the name is the Mac's"
    )
  }

  static func spotlight(_ name: String) -> String {
    String(
      localized: "Spotlight on \(name)",
      comment: "Menu bar, or View in the bar: the Mac's menu, sends ⌘Space; the name is the Mac's"
    )
  }

  static let showKeys = String(
    localized: "Show Keys",
    comment: "Menu bar's View, or View in the bar: shows the row of Esc, Tab, the modifiers and the arrows"
  )

  static let hideKeys = String(
    localized: "Hide Keys",
    comment: "Menu bar's View, or View in the bar: hides the row of Esc, Tab, the modifiers and the arrows"
  )

  static let useTrackpad = String(
    localized: "Use Trackpad",
    comment: "Menu bar's View, or View in the bar, while controlling in Touch: one finger moves a pointer from now on"
  )

  static let useTouch = String(
    localized: "Use Touch",
    comment:
      "Menu bar's View, or View in the bar, while controlling in Trackpad: a tap clicks where it lands from now on"
  )

  static let gestures = String(
    localized: "Gestures",
    comment: "Menu bar: Help, lists the gestures that work on the Mac's picture"
  )

  static func quitApp(_ name: String) -> String {
    String(
      localized: "Quit App on \(name)",
      comment: "Menu bar, or View in the bar: the Mac's menu, sends ⌘Q, which iOS keeps; the name is the Mac's"
    )
  }
}
