import EchoUI
import Foundation

/// The iPad window's words. A Mac's row and page say what the Mac's window says (``MacWords``).
enum MobileWords {
  static let iPad = String(localized: "iPad", comment: "iPad: what the Macs call this iPad until it is named")
  static let yourMacs = String(localized: "Your Macs", comment: "iPad: the sidebar's title over the person's Macs")
  static let looking = String(
    localized: "Looking for your Macs…",
    comment: "iPad: in the sidebar and on the page for adding a Mac, while a look finds none yet"
  )
  static let addMac = String(localized: "Add a Mac…", comment: "iPad: the sidebar's last row")
  static let addMacTitle = String(localized: "Add a Mac", comment: "iPad: the page for adding a Mac")
  static let getEcho = String(
    localized: "Echo needs to be open on your Mac too. Get it at echotail.net.",
    comment: "iPad: on the page for adding a Mac, above Share"
  )
  static let share = String(
    localized: "Share",
    comment: "iPad: shares where Echo for the Mac is downloaded, to send it to the Mac"
  )
  static let pairNearby = String(
    localized: "Pair while you're near your Mac: someone at it needs to click Allow.",
    comment: "Add a Mac: under the Macs found on this network"
  )
  static let onThisNetwork = String(
    localized: "On this network",
    comment: "Add a Mac: the heading over the Macs found on this network"
  )
  static let pair = String(localized: "Pair", comment: "iPad: pairs with a Mac found on this network")
  static let lookAgain = String(localized: "Look Again", comment: "iPad: looks for the Macs again")
  static let noneNearby = String(
    localized: "Echo found no Macs on this network. If Local Network is off for Echo, turn it on in Settings.",
    comment: "iPad: on the page for adding a Mac, above Open Settings, once a look found no Mac on this network"
  )
  static let openSettings = String(
    localized: "Open Settings",
    comment: "iPad: opens Echo's page in the iPad's Settings, where Local Network is turned on"
  )
  static let noNewMacs = String(
    localized: "No new Macs on this network. Your Macs are in the sidebar.",
    comment: "Add a Mac: a look ended and found only Macs that are already paired"
  )
  static let overTailscale = String(
    localized: "Over Tailscale",
    comment: "Add a Mac: the heading over the field for a Mac's Tailscale name"
  )
  static let typedHint = String(
    localized: "Type its Tailscale name, such as studio.example.ts.net, or its address.",
    comment: "Add a Mac: under the field for a Mac's Tailscale name or address and its Pair"
  )
  static let typedPlaceholder = String(
    localized: "Name or address",
    comment: "iPad: in the field for a Mac's Tailscale name or address while nothing is typed"
  )
  static let typedCantReach = String(
    localized: "Check the name, and that Tailscale is on here and on that Mac.",
    comment: "iPad: under Can't reach and the name or address typed, when nothing answered there"
  )
  static let addByName = String(
    localized: "Add by Name",
    comment: "iPad: under the note of a paired Mac with no Tailscale route kept; shows the page for adding a Mac"
  )
  static let cantStart = String(localized: "Echo can't start", comment: "iPad: the title when its key can't be read")
  static let keyUnreadable = String(
    localized: "Echo couldn't read or make this iPad's key. Restart this iPad, then open Echo again.",
    comment: "iPad: what to do when its key can't be read"
  )
  static let settings = String(localized: "Settings", comment: "iPad: the sidebar's gear, which opens Settings")
  static let yourMacSees = String(
    localized: "Your Mac will see this iPad as",
    comment: "iPad: over the field for this iPad's name on the page for adding a Mac, until it first pairs"
  )

  /// What VoiceOver calls a Mac's picture: "Studio's screen".
  ///
  /// - Parameter name: The Mac's name.
  /// - Returns: The picture's name.
  static func screen(of name: String) -> String {
    String(localized: "\(name)'s screen", comment: "iPad: what VoiceOver calls the Mac's picture, by the Mac's name")
  }

  static func noRouteAway(_ name: String) -> String {
    let name = name.inSentence
    return String(
      localized: """
        Away from its network, Echo reaches \(name) only over Tailscale. Turn on Tailscale on \(name), then open it \
        once from its network, or add it by its Tailscale name.
        """,
      comment: "iPad: under Open, on the page of a paired Mac out of reach with no Tailscale route kept"
    )
  }

  static func seesAs(_ name: String) -> String {
    let name = name.inSentence
    return String(
      localized: "\(name) will see this iPad as",
      comment: "iPad: over the field for this iPad's name on a Mac's page, until it first pairs; the name is the Mac's"
    )
  }
}
