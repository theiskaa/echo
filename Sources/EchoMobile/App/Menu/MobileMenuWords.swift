import Foundation

/// The words of the menu bar's items that only iOS shows.
nonisolated enum MobileMenuWords {
  static func switchApps(_ name: String) -> String {
    String(
      localized: "Switch Apps on \(name)",
      comment: "iPad menu bar: the Mac's menu, sends ⌘Tab; the name is the Mac's"
    )
  }

  static func spotlight(_ name: String) -> String {
    String(
      localized: "Spotlight on \(name)",
      comment: "iPad menu bar: the Mac's menu, sends ⌘Space; the name is the Mac's"
    )
  }

  static let showKeys = String(
    localized: "Show Keys",
    comment: "iPad menu bar: View, shows the row of Esc, Tab, the modifiers and the arrows while controlling the Mac"
  )

  static let hideKeys = String(
    localized: "Hide Keys",
    comment: "iPad menu bar: View, hides the row of Esc, Tab, the modifiers and the arrows"
  )

  static let gestures = String(
    localized: "Gestures",
    comment: "iPad menu bar: Help, lists the gestures that work on the Mac's picture"
  )

  static func quitApp(_ name: String) -> String {
    String(
      localized: "Quit App on \(name)",
      comment: "iPad menu bar: the Mac's menu, sends ⌘Q, which iPadOS keeps; the name is the Mac's"
    )
  }
}
