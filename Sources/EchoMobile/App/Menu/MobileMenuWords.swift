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

  static func quitApp(_ name: String) -> String {
    String(
      localized: "Quit App on \(name)",
      comment: "iPad menu bar: the Mac's menu, sends ⌘Q, which iPadOS keeps; the name is the Mac's"
    )
  }
}
