import EchoFront
import EchoUI
import Foundation

/// The introduction's words that only iOS says; those the Mac says too are in ``IntroductionWords``.
enum MobileIntroductionWords {
  static func welcomeLine(_ here: Here) -> String {
    switch here {
    case .mac, .iPad:
      String(
        localized: "See your Mac's screen here, and use it with your keyboard, trackpad or fingers.",
        comment: "iPad: the introduction's first page, under Get Started with Echo"
      )
    case .iPhone:
      String(
        localized: "See your Mac's screen here, and use it with your fingers or a keyboard.",
        comment: "iPhone: the introduction's first page, under Get Started with Echo"
      )
    }
  }

  static let onMacTitle = String(
    localized: "First, on your Mac",
    comment: "The introduction on iOS: the title of the page that says what to do on the Mac first"
  )

  static func onMacLine(_ here: Here) -> String {
    String(
      localized: "Echo has to be open there too. Then it can be found from \(here.inHand.named).",
      comment: "The introduction on iOS: under First, on your Mac; the device is named as \"this iPhone\""
    )
  }

  /// What to do on the Mac, a step each, the names of what to choose there in bold.
  static let steps = [
    AttributedString(
      localized: "Open **Echo** on your Mac.",
      comment: "The introduction on iOS: the first step on the Mac; the word in ** is bold"
    ),
    AttributedString(
      localized: """
        Choose **\(SettingLabelWords.shareThisMac)**, then **\(IntroductionWords.next)**. It's in Echo's menu too.
        """,
      comment: "The introduction on iOS: the second step on the Mac; the words in ** are bold"
    ),
  ]

  /// What Echo's menu there says, as the page draws it.
  static let menu = DrawnMenuState(
    share: SettingLabelWords.shareThisMac,
    pair: String(
      localized: "\(SettingLabelWords.pairIPhoneOrIPad)…",
      comment: "The introduction on iOS: a row of the drawn menu of Echo on the Mac; the pairing sheet's title"
    ),
    settings: MenuBarWords.settings
  )

  static let foundOne = String(
    localized: "Found a Mac",
    comment: "The introduction on iOS: the title once a look found one Mac to pair with"
  )
  static let foundSome = String(
    localized: "Found some Macs",
    comment: "The introduction on iOS: the title once a look found more than one Mac to pair with"
  )
  static let foundLine = String(
    localized: "Pair with yours once. After that it's remembered.",
    comment: "The introduction on iOS: under Found a Mac, over the Macs found, as one may be someone else's"
  )
  static let notHere = String(
    localized: "Not here? In Echo on your Mac, turn on \(SettingLabelWords.shareThisMac).",
    comment: "The introduction on iOS: under the Macs found, where the person's own isn't one of them"
  )

  static let noneTitle = String(
    localized: "No Mac yet",
    comment: "The introduction on iOS: the title once a look found no Mac, while Echo keeps looking"
  )

  static func noneLine(scans: Bool) -> String {
    if scans {
      String(
        localized: "Echo keeps looking. On another network? Scan your Mac's code, with Tailscale on both.",
        comment: "The introduction on iOS: under No Mac yet; both are the Mac and this device"
      )
    } else {
      String(
        localized: "Echo keeps looking. On another network? Type its name, with Tailscale on both.",
        comment: "The introduction on iOS: under No Mac yet, where this device can't scan; the name is the Mac's"
      )
    }
  }

  static let askingTitle = String(
    localized: "Find your Mac",
    comment: "The introduction on iOS: the title before the first look, also under the Local Network question"
  )

  static func askingLine(scans: Bool) -> String {
    if scans {
      String(
        localized: "On the same network, it shows here by itself. Or scan the code your Mac shows.",
        comment: "The introduction on iOS: under Find your Mac"
      )
    } else {
      String(
        localized: "On the same network, it shows here by itself.",
        comment: "The introduction on iOS: under Find your Mac, where this device can't scan"
      )
    }
  }

  static let lookingTitle = String(
    localized: "Looking for your Mac",
    comment: "The introduction on iOS: the title while the first look is under way"
  )
  static let lookingLine = String(
    localized: "On this network.",
    comment: "The introduction on iOS: under Looking for your Mac"
  )

  static let scanInstead = String(
    localized: "Scan a Code Instead",
    comment: "The introduction on iOS: the button that scans a Mac's code, rather than wait for a look to find it"
  )
}
