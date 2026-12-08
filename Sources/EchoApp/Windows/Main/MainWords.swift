import Foundation

/// The main window's words. A Mac's state in the sidebar is the panel's (``MenuWords``), so the two lists agree.
enum MainWords {
  static let windowTitle = String(localized: "Echo", comment: "Main window: its title, in the Window menu")
  static let thisMac = String(localized: "This Mac", comment: "Main window: the sidebar's heading over this Mac")
  static let thisMacShared = String(localized: "Shared", comment: "Main window: this Mac is shared")
  static let thisMacNotShared = String(localized: "Not shared", comment: "Main window: this Mac is not shared")
  static let needsScreenRecording = String(
    localized: "Needs Screen Recording",
    comment: "Main window: this Mac is shared, but Screen Recording is off for Echo; a click opens Settings"
  )
  static let cantBeControlled = String(
    localized: "Can't be controlled yet",
    comment: "Main window: this Mac is shared, but Accessibility is off for Echo; a click opens Settings"
  )
  static let addMac = String(localized: "Add a Mac…", comment: "Main window: the sidebar's last row")
  static let addMacTitle = String(localized: "Add a Mac", comment: "Main window: the page for adding a Mac")
  static let noMacsDetail = String(
    localized: """
      On your other Mac, open Echo and turn on Share this Mac. It shows up here when both are on Tailscale or the \
      same network.
      """,
    comment: "Main window: what to do on the other Mac, on the page with no Macs and the page for adding one"
  )
  static let lookAgain = String(localized: "Look Again", comment: "Main window: looks for the other Macs again")
  static let settings = String(localized: "Settings", comment: "Main window: the gear at the sidebar's foot")
  static let showSidebar = String(localized: "Show Sidebar", comment: "Main window and View menu: shows the sidebar")
  static let hideSidebar = String(localized: "Hide Sidebar", comment: "Main window and View menu: hides the sidebar")
  static let takesControl = String(
    localized: "takes control",
    comment: "Main window: the hint as a visit's picture arrives, after the control shortcut, ⌘ Esc unless changed"
  )
  static let stay = String(localized: "Stay", comment: "Main window: keeps the Mac open, from the switch prompt")
  static let switchMacs = String(
    localized: "Switch",
    comment: "Main window: leaves the Mac open for the one picked, from the switch prompt"
  )

  static func leave(_ open: String, for picked: String) -> String {
    String(
      localized: "Leave \(open) for \(picked)?",
      comment: "Main window: the switch prompt's question; the Mac open, then the one picked"
    )
  }

  static func oneAtATime(_ open: String) -> String {
    String(
      localized: "One Mac at a time: \(open) is told you left.",
      comment: "Main window: the switch prompt's line; the name is the Mac open"
    )
  }
}
