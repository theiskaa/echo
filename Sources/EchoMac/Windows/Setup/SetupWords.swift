import EchoFront
import Foundation

/// Setup's words.
enum SetupWords {
  // The most Macs it names, so their line stays short on a network of many.
  private static let namedAtMost = 3

  static let title = String(localized: "Welcome to Echo", comment: "Setup: title")
  static let othersControl = String(
    localized: "So your other devices can click and type here.",
    comment: "Setup and the permission guide, under Accessibility while it is off: what it is for"
  )
  static let othersSee = String(
    localized: "So your other devices can see this screen.",
    comment: "Setup and the permission guide, under Screen Recording while it is off: what it is for"
  )
  static let shortcutsGo = String(
    localized: "So ⌘Space and ⌘Tab go to your other Macs.",
    comment: "Setup and the permission guide: what Accessibility is for on a Mac that isn't shared"
  )
  static let thisMac = String(localized: "This Mac", comment: "Setup: group")
  static let shareDetail = String(
    localized: "You approve each device the first time.",
    comment: "Setup: under the switch Share this Mac"
  )
  static let theyControl = String(
    localized: "So they can click and type here.",
    comment: "Setup: under Accessibility once it is on; they are the devices the person approves"
  )
  static let screenRecording = String(
    localized: "Screen Recording",
    comment: "Setup: Screen & System Audio Recording, by a shorter name"
  )
  static let theySee = String(
    localized: "So they can see this screen.",
    comment: "Setup: under Screen Recording once it is on; they are the devices the person approves"
  )
  static let devices = String(localized: "Your other devices", comment: "Setup: group")
  static let noMacs = String(localized: "No other Macs yet", comment: "Setup: no Mac sharing was found")
  static let noMacsDetail = String(
    localized: "Open Echo on the other Mac and turn on \(SettingLabelWords.shareThisMac).",
    comment: "Setup: under No other Macs yet"
  )
  static let tailscale = String(localized: "Tailscale", comment: "Setup: a way of finding Macs")
  static let findsAnywhere = String(
    localized: "Finds your Macs anywhere, not only on this network.",
    comment: "Setup: Tailscale is missing"
  )
  static let getTailscale = String(localized: "Get Tailscale", comment: "Setup: opens Tailscale's download page")
  static let sameAccount = String(
    localized: "To find your Macs anywhere, sign in to the same account on each.",
    comment: "Setup: Tailscale is here, but no other Mac is online there"
  )
  static let openTailscale = String(localized: "Open Tailscale", comment: "Setup: opens the Tailscale app")
  static let phone = String(localized: "iPhone or iPad", comment: "Setup: the row that shows a code to pair one")
  static let more = String(
    localized: "More choices are in Settings › Sharing.",
    comment: "Setup: at the bottom, beside Later and Done"
  )
  static let later = String(localized: "Later", comment: "Setup: closes it for good, with something left to allow")
  static let done = String(localized: "Done", comment: "Setup: closes it for good")

  static func allow(_ permission: String) -> String {
    String(
      localized: "Allow \(permission)",
      comment: "Setup: a permission still to allow, by its name in System Settings, beside the button Allow…"
    )
  }

  static func left(_ count: Int) -> String {
    switch count {
    case 0: String(localized: "Ready. Echo is in the menu bar.", comment: "Setup: under its title, all done")
    case 1: String(localized: "One thing left, then it's ready.", comment: "Setup: under its title")
    case 2: String(localized: "Two things left, then it's ready.", comment: "Setup: under its title")
    default: String(localized: "Three things left, then it's ready.", comment: "Setup: under its title")
    }
  }

  static func found(_ count: Int) -> String {
    count == 1
      ? String(localized: "1 Mac found", comment: "Setup: Macs that are shared, one")
      : String(localized: "\(count) Macs found", comment: "Setup: Macs that are shared, more than one")
  }

  static func list(_ names: [String]) -> String {
    let left = names.count - namedAtMost
    let more = String(localized: "\(left) more", comment: "Setup: ends a list of Macs, such as Studio, iMac and 4 more")
    let shown = left > 0 ? names.prefix(namedAtMost) + [more] : names
    return shown.formatted(.list(type: .and))
  }
}
