import EchoFront
import EchoWire
import Foundation

/// The words of the sheet that pairs an iPhone or iPad, and of the rows that open it.
enum PairCodeWords {
  static let menu = String(
    localized: "\(SettingLabelWords.pairIPhoneOrIPad)…",
    comment: "Menu bar panel: opens the pairing sheet; the sheet's title, then an ellipsis"
  )
  static let rowDetail = String(
    localized: "Scan a code with Echo on your iPhone or iPad.",
    comment: "Settings, Sharing, and the main window's pair page: under Pair iPhone or iPad"
  )
  static let changeLater = String(
    localized: "You can change these later in Settings › Macs.",
    comment: "Pairing sheet: under Sound and Unlock, for the device that scanned the code"
  )
  static let showCode = String(
    localized: "Show Code",
    comment: "Settings, Sharing, Setup and the main window's pair page: opens the pairing sheet"
  )
  static let scan = String(
    localized: "Scan this code with Echo on your iPhone or iPad.",
    comment: "Pairing sheet: under the code"
  )
  static let preparing = String(
    localized: "Getting the code ready…",
    comment: "Pairing sheet: until the code shows, in one line"
  )
  static let cantScanTitle = String(
    localized: "Can't scan?",
    comment: "Pairing sheet: the link that opens the ways to pair without a camera"
  )
  static let cantScan = String(
    localized: "Pair from Echo's list on your iPhone or iPad, or type this Mac's Tailscale name.",
    comment: "Pairing sheet: the ways to pair without a camera"
  )
  static let close = String(localized: "Close", comment: "Pairing sheet: closes it")
  static let tailscaleOff = String(
    localized: "Tailscale is off on this Mac, so only a device on this network can pair.",
    comment: "Pairing sheet: the code carries no route into the tailnet"
  )
  static let stopped = String(localized: "This code has stopped.", comment: "Pairing sheet: five minutes with no scan")
  static let showNew = String(localized: "Show a New Code", comment: "Pairing sheet: once a code has stopped")
  static let sharingOff = String(
    localized: "Turn on \(SettingLabelWords.shareThisMac) to pair.",
    comment: "Pairing sheet: this Mac isn't shared"
  )
  static let turnOn = String(localized: "Turn On", comment: "Pairing sheet: turns Share this Mac on")
  static let inPicture = String(
    localized: "A device watching this Mac could see the code.",
    comment: "Pairing sheet: the sheet couldn't be left out of the shared picture, in one line; Try Again is under it"
  )
  static let nowhere = String(
    localized: "This Mac has no network name and Tailscale is off.",
    comment: "Pairing sheet: no code can say where to find this Mac, in one line; Try Again is under it"
  )
  static let codeLabel = String(
    localized: "Code to scan with Echo on your iPhone or iPad",
    comment: "Pairing sheet: VoiceOver's name for the code"
  )

  static func allow(_ name: String) -> String {
    String(localized: "Allow \(name)?", comment: "Pairing sheet, after a scan: title")
  }

  static func scanned(_ name: String, device: ViewerKind) -> String {
    switch device {
    case .iPad:
      String(
        localized: "\(name) scanned the code on this Mac. Allow it only if your iPad says Click Allow.",
        comment: "Pairing sheet, after an iPad's scan: the name is whatever the iPad chose"
      )
    case .iPhone:
      String(
        localized: "\(name) scanned the code on this Mac. Allow it only if your iPhone says Click Allow.",
        comment: "Pairing sheet, after an iPhone's scan: the name is whatever the iPhone chose"
      )
    case .mac:
      String(
        localized: "\(name) scanned the code on this Mac. Allow it only if your other Mac says Click Allow.",
        comment: "Pairing sheet, after a Mac took the code: the name is whatever that Mac chose"
      )
    }
  }
}
