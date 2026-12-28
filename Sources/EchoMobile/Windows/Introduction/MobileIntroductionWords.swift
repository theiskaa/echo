import EchoFront
import EchoUI
import Foundation

/// The introduction's words that only iOS says; those the Mac says too are in ``IntroductionWords``.
enum MobileIntroductionWords {
  static func welcomeLine(_ here: Here) -> String {
    String(
      localized: "See and use your other devices from \(here.inHand.named).",
      comment: "The introduction on iOS: under Welcome to Echo; the device is named as \"this iPhone\""
    )
  }

  static let findTitle = String(
    localized: "Find your devices",
    comment: "The introduction on iOS: the title until a look found a Mac"
  )
  static let findLine = String(
    localized: "Keep Echo open on the device you want to see. It shows up here by itself.",
    comment: "The introduction on iOS: under Find your devices"
  )
  static let looking = String(
    localized: "Looking for your devices…",
    comment: "The introduction on iOS: the row where the first Mac found will be"
  )

  /// What to do on the Mac where no look found it, the names of what to choose there in bold.
  static let help = FindingHelpState(
    title: String(
      localized: "Not showing up?",
      comment: "The introduction on iOS: over what to do on the Mac, once a look found none"
    ),
    steps: [
      AttributedString(
        localized: "Open **Echo** on the device you want to see.",
        comment: "The introduction on iOS: the first step on the Mac; the word in ** is bold"
      ),
      AttributedString(
        localized: "Open **Echo’s menu** in the menu bar and turn on **\(SettingLabelWords.shareThisMac.unbroken)**.",
        comment: "The introduction on iOS: the second step on the Mac; the words in ** are bold"
      ),
    ],
    get: String(
      localized: "No Echo there yet? It’s\u{00A0}at\u{00A0}echotail.net.",
      comment: "The introduction on iOS: under the steps on the Mac, where to get Echo for it"
    )
  )

  static let offLine = String(
    localized: "Turn on Local Network, or add a device another way.",
    comment: "The introduction on iOS: under Echo can't look around, over the card that says Local Network is off"
  )
  /// Why Echo can't look, once a look found Local Network off for it.
  static let off = FindingOffState(
    symbol: "wifi.exclamationmark",
    title: String(
      localized: "Local Network is off",
      comment: "The introduction on iOS: on a card, why Echo can't look for devices; Open Settings is under it"
    ),
    detail: String(
      localized: "Echo needs it to find devices on this network.",
      comment: "The introduction on iOS: under Local Network is off"
    ),
    openSettings: MobileWords.openSettings
  )

  /// The title once a look found Macs to pair with.
  ///
  /// - Parameter count: How many.
  /// - Returns: The title.
  static func found(_ count: Int) -> String {
    count == 1
      ? String(localized: "Found a device", comment: "The introduction on iOS: the title once a look found one Mac")
      : String(
        localized: "Found \(count) devices",
        comment: "The introduction on iOS: the title once a look found more"
      )
  }

  static let foundLine = String(
    localized: "Pair with yours once. After that it’s remembered.",
    comment: "The introduction on iOS: under Found a device, over the Macs found, as one may be someone else's"
  )
  static let notHere = String(
    localized: "Don’t see yours?",
    comment: "The introduction on iOS: under the Macs found, before Look Again"
  )
}
