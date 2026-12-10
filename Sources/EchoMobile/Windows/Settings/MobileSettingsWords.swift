import EchoFront
import Foundation

/// The words of the iPad's Settings.
enum MobileSettingsWords {
  static let title = String(localized: "Settings", comment: "iPad Settings: the title")
  static let done = String(localized: "Done", comment: "iPad Settings: closes it")
  static let thisIPad = String(localized: "This iPad", comment: "iPad Settings: the group over this iPad's name")
  static let name = String(localized: "Name", comment: "iPad Settings: this iPad's name, as the Macs see it")
  static let macs = String(localized: "Macs", comment: "iPad Settings: the group of the Macs this iPad opens")
  static let none = String(
    localized: "None yet. A Mac you pair with is listed here.",
    comment: "iPad Settings: in place of the Macs, before any is paired"
  )
  static let whileControlling = String(
    localized: "While you control",
    comment: "iPad Settings: the group over the switch for ⌥Tab and ⌥Space"
  )
  static let remaps = String(
    localized: "Use ⌥Tab and ⌥Space for ⌘Tab and ⌘Space on your Mac",
    comment: "iPad Settings: the switch that sends ⌥Tab and ⌥Space to the Mac as ⌘Tab and ⌘Space"
  )
  static let forget = String(localized: "Forget", comment: "iPad Settings: forgets a Mac, on its row and as asked")

  static func remapsDetail(here: Here) -> String {
    switch here {
    case .mac:
      String(
        localized: "macOS keeps ⌘Tab and ⌘Space for itself.",
        comment: "Settings: under the switch for ⌥Tab and ⌥Space"
      )
    case .iPad:
      String(
        localized: "iPadOS keeps ⌘Tab and ⌘Space for itself.",
        comment: "iPad Settings: under the switch for ⌥Tab and ⌥Space"
      )
    }
  }

  static func forgetQuestion(_ name: String) -> String {
    String(localized: "Forget \(name)?", comment: "iPad Settings: asked before forgetting a Mac; the name is the Mac's")
  }

  static func forgetDetail(_ name: String) -> String {
    String(
      localized: "To open it again, pair again while you're near it. On \(name), forget this iPad too.",
      comment: "iPad Settings: under the question before forgetting a Mac; the name is the Mac's"
    )
  }
}
