import EchoFront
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
  static let noMacsLine = String(
    localized: "To pair another Mac, turn on \(SettingLabelWords.shareThisMac) on it.",
    comment: "Main window, pair page: under the card while no Mac that isn't paired was found"
  )
  static let noKeyLine = String(
    localized: "Echo can't look for Macs without this Mac's key.",
    comment: "Main window, pair page: under the card while this Mac has no key to look with"
  )
  static let pair = String(
    localized: "Pair a Device",
    comment: "Main window: the plus beside Your Macs in the sidebar, which opens the pair page"
  )
  static let nearbyNotPaired = String(
    localized: "Nearby, not paired",
    comment: "Main window: the sidebar's heading over the Macs found that this one isn't paired with"
  )
  static let pairLine = String(
    localized: "Show a code on this Mac, then scan it with Echo on your iPhone or iPad.",
    comment: "Main window, pair page: under the title, before the code shows"
  )
  static let nearbyMacs = String(
    localized: "Nearby Macs",
    comment: "Main window, pair page: heading over the Macs found"
  )
  static let pairMac = String(
    localized: "Pair",
    comment: "Main window, the sidebar and the pair page: pairs with the Mac in that row"
  )
  static let lookingForMacs = String(
    localized: "Looking for Macs…",
    comment: "Main window, pair page: while a look for the Macs under way"
  )
  static let settings = String(localized: "Settings", comment: "Main window: the gear at the sidebar's foot")
  static let showSidebar = String(localized: "Show Sidebar", comment: "Main window and View menu: shows the sidebar")
  static let hideSidebar = String(localized: "Hide Sidebar", comment: "Main window and View menu: hides the sidebar")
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

  static func leavesFirst(_ open: String, then detail: String) -> String {
    String(
      localized: "You leave \(open) first. \(detail)",
      comment: "Main window: under Forget's question for the Mac open here; its name, then what forgetting does"
    )
  }
}
