import EchoFront
import Foundation

/// The main window's words. A Mac's state in the sidebar is the panel's (``MenuWords``), so the two lists agree.
enum MainWords {
  static let windowTitle = String(localized: "Echo", comment: "Main window: its title, in the Window menu")
  static let thisMac = String(localized: "This Mac", comment: "Main window: the sidebar’s heading over this Mac")
  static let thisMacShared = String(
    localized: "Sharing is on",
    comment: "Main window and menu bar item, spoken: this Mac is shared; the panel too, while a permission is off"
  )
  static let screenRecordingOff = String(
    localized: "Screen Recording is off",
    comment: "Main window and panel, under this Mac: shared, but Screen Recording is off for Echo; Allow… is under it"
  )
  static let screenRecordingOffDetail = String(
    localized: "Others can’t see this Mac.",
    comment: "Main window and panel, under Screen Recording is off"
  )
  static let turnOnThenReopen = String(
    localized: "Turn it on, then reopen Echo.",
    comment: """
      Main window, under Screen Recording is off, once the person was asked for it: a running app is told only after \
      it reopens, so it may be on by now; Reopen is under it
      """
  )
  static let cantBeSeen = String(
    localized: "Others can’t see this Mac",
    comment: "Main window, under this Mac: macOS refuses its picture though Screen Recording is on for Echo"
  )
  static let reopenToFix = String(
    localized: "Reopen Echo to fix it.",
    comment: "Main window, under Others can't see this Mac; Reopen is under it"
  )

  static func accessibilityOff(_ name: String) -> String {
    String(
      localized: "\(name) is off",
      comment: """
        Main window and panel, under this Mac: it is shared, but Accessibility is off for Echo; the name is the one \
        System Settings has for it; Allow… is under it
        """
    )
  }

  static let accessibilityOffDetail = String(
    localized: "Others can’t click or type.",
    comment: "Main window and panel, under Accessibility is off"
  )
  static let pairTitle = String(
    localized: "Pair a Device",
    comment: "Main window, pair page: its title, as the sidebar's Pair… opens it"
  )
  static let pairFirstTitle = String(
    localized: "Pair a device to open",
    comment: "Main window, pair page: its title while this Mac knows no other"
  )
  static let addMacLine = String(
    localized:
      "On the device you want to see, open Echo and turn on sharing. Then click \(MacWords.lookAgain).",
    comment: "Main window, pair page: under its title, how another Mac shows up; the button Look Again is under it"
  )
  static let notHere = String(
    localized: "Not here? On that device, open Echo and turn on sharing.",
    comment: "Main window, pair page: under the devices found, for one that isn't among them"
  )
  static let localNetworkOff = String(
    localized: """
      Local Network is off for Echo, so it can’t find devices on this network. Turn it on in System Settings, under \
      Privacy & Security.
      """,
    comment: """
      Main window, pair page, and the panel under an empty Mac list: in place of what to do on the other Mac while \
      Local Network is off for Echo
      """
  )
  static let cantLook = String(
    localized: "Echo can’t look for devices",
    comment: "Main window, pair page: its title while this Mac's key can't be read; under it, what to do"
  )
  static let sharesThenCode = String(
    localized: "Turns on sharing, then shows a code.",
    comment: "Main window, pair page: under Pair iPhone or iPad while this Mac isn't shared, what Show Code does"
  )
  static let nearby = String(
    localized: "Nearby",
    comment: "Main window, the sidebar and Pair…: heading over the devices found that this one isn't paired with"
  )
  static let openSystemSettings = String(
    localized: "Open System Settings",
    comment: "Main window, pair page: opens System Settings where Local Network is turned on for Echo"
  )
  static let tryAgain = String(
    localized: "Try Again",
    comment: "Main window, a Mac’s page: opens a Mac that didn’t answer the last time it was asked"
  )
  static let pairMac = String(
    localized: "Pair",
    comment: "Main window, the sidebar, the pair page and the page of a Mac not yet paired: pairs with that Mac"
  )
  static let settings = String(localized: "Settings", comment: "Main window: the gear at the sidebar’s foot")
  static let showSidebar = String(localized: "Show Sidebar", comment: "Main window and View menu: shows the sidebar")
  static let hideSidebar = String(localized: "Hide Sidebar", comment: "Main window and View menu: hides the sidebar")
  static let stay = String(localized: "Stay", comment: "Main window: keeps the Mac open, from the switch prompt")
  static let switchMacs = String(
    localized: "Switch",
    comment: "Main window: leaves the Mac open for the one picked, from the switch prompt"
  )
  static let leaveMac = String(
    localized: "Leave",
    comment: "Main window: leaves the Mac open for the pair page, from the switch prompt"
  )

  static func leave(_ open: String, for picked: String) -> String {
    String(
      localized: "Leave \(open) for \(picked)?",
      comment: "Main window: the switch prompt's question; the Mac open, then the one picked"
    )
  }

  static func leaveToPair(_ open: String) -> String {
    String(
      localized: "Leave \(open) to pair another device?",
      comment: "Main window: the switch prompt's question once Pair… is chosen; the name is the Mac open"
    )
  }

  static func oneAtATime(_ open: String) -> String {
    String(
      localized: "One device at a time: \(open) is told you left.",
      comment: "Main window: the switch prompt's line; the name is the Mac open"
    )
  }

  static func leavesFirst(_ open: String, then detail: String) -> String {
    String(
      localized: "You leave \(open) first. \(detail)",
      comment: """
        Main window, and Settings › Devices: under the question of Forget…, or of Stop Opening It from Here…, for the \
        Mac open here; its name, then what that does
        """
    )
  }

  static func stillOpens(_ name: String, controls: Bool, shared: Bool, then detail: String) -> String {
    switch (shared, controls) {
    case (true, true):
      String(
        localized: """
          \(name) can still open and control this Mac until you choose \(MacWords.dontLetOpen) in Settings › Devices \
          here. \(detail)
          """,
        comment: """
          Main window: under Forget’s question for a Mac this one also lets in to control it; its name, the item Don’t \
          Let It Open This Mac, then what else forgetting leaves
          """
      )
    case (true, false):
      String(
        localized: """
          \(name) can still open and watch this Mac until you choose \(MacWords.dontLetOpen) in Settings › Devices \
          here. \(detail)
          """,
        comment: """
          Main window: under Forget’s question for a Mac this one also lets in, only to watch; its name, the item \
          Don’t Let It Open This Mac, then what else forgetting leaves
          """
      )
    case (false, true):
      String(
        localized: """
          Whenever this Mac is shared, \(name) can open and control it until you choose \(MacWords.dontLetOpen) in \
          Settings › Devices here. \(detail)
          """,
        comment: """
          Main window: as the question for a Mac this one also lets in to control it, while this Mac isn’t shared, so \
          no Mac can open it now
          """
      )
    case (false, false):
      String(
        localized: """
          Whenever this Mac is shared, \(name) can open and watch it until you choose \(MacWords.dontLetOpen) in \
          Settings › Devices here. \(detail)
          """,
        comment: """
          Main window: as the question for a Mac this one also lets in, only to watch, while this Mac isn’t shared, so \
          no Mac can open it now
          """
      )
    }
  }
}
