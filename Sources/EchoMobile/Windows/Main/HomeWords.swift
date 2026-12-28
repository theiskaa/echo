import EchoFront
import EchoLink
import EchoUI
import Foundation

/// The home's words on iOS: its headings, what it says with no Mac, a Mac's state in plain words, the cards' and the
/// rows' lines, what the card of the Mac opened last says to check, and what VoiceOver says of each.
enum HomeWords {
  // The app's name, the same in every language.
  static let title = "Echo"
  static let openNow = String(localized: "Open now", comment: "Home: the heading over the Mac a visit is open to")
  static let lastOpened = String(
    localized: "Last opened",
    comment: "Home: the heading over the card of the Mac opened last"
  )
  static let otherMacs = String(
    localized: "Other Devices",
    comment: "Home: the heading over the paired Macs under the card"
  )
  static let nearby = String(
    localized: "Nearby",
    comment: "Home: the heading over the Macs found nearby and never paired"
  )
  static let notHere = String(
    localized: "Not here?",
    comment: "Home with no Mac yet: the heading over what to do on the Mac, under the Macs found nearby"
  )
  static let openControlling = String(
    localized: "Take Control",
    comment: "Home: in a paired Mac's menu; opens the Mac and controls it at once, where a tap opens it to watch"
  )
  static let details = String(localized: "Details", comment: "Home: in a paired Mac’s menu; shows the Mac’s page")
  static let more = String(
    localized: "More",
    comment: "VoiceOver: the button on the card of the Mac opened last that opens its menu"
  )
  static let ready = String(localized: "Ready", comment: "Home: a Mac’s state, sharing and ready to open")
  static let sharingOff = String(
    localized: "Sharing is off",
    comment: "Home, and the Mac's own page: a Mac's state, there but with Share this Mac off"
  )
  static let pairing = String(
    localized: "Pairing",
    comment: "Home: a Mac's state while its code is compared, or while it asks its person to allow this device"
  )
  static let notPaired = String(localized: "Not paired", comment: "Home: a Mac’s state, found nearby, never paired")
  static let didntAnswer = String(
    localized: "Didn’t answer",
    comment: "Home: a Mac's state, just after opening it found nothing answering"
  )
  static let tryAgain = String(
    localized: "Try Again",
    comment: "Home: the button on the card of a Mac that didn't answer, which opens it again"
  )
  static let checkAwake = String(
    localized: "It’s awake and on power",
    comment: "Home: on the card of a Mac that didn't answer, a thing to check on it"
  )
  static let checkSharing = String(
    localized: "\(SettingLabelWords.shareThisMac) is on",
    comment: "Home: on the card of a Mac that didn't answer, a thing to check on it"
  )
  static let checkTailscale = String(
    localized: "Tailscale is on, here too, if you’re away",
    comment: "Home: on the card of a Mac that didn't answer, a thing to check on it and here"
  )
  // Whole on one line: at the end of a step it would leave "Mac." alone on the next.
  private static let shareThisMac = SettingLabelWords.shareThisMac.inSentence

  /// The first step on the Mac, while this device knows none: getting Echo there.
  ///
  /// - Parameter site: Where Echo is downloaded, "echotail.net".
  /// - Returns: The step, the address in bold.
  static func getEcho(_ site: String) -> AttributedString {
    AttributedString(
      localized: "On the device you want to see, get Echo at **\(site)**.",
      comment: "Home, while this device knows no Mac: the first step; the web address between ** is bold"
    )
  }

  static let turnOnSharing = AttributedString(
    localized: "Open **Echo’s menu** in the menu bar and turn on **\(shareThisMac)**.",
    comment: "Home, while this device knows no Mac: the second step, on the Mac; the words in ** are bold"
  )

  /// What to do on a Mac that isn't sharing, a step each.
  ///
  /// - Parameter name: The Mac's name.
  /// - Returns: The steps, the names of what to choose there in bold.
  static func turnOnSharing(_ name: String) -> [AttributedString] {
    [
      AttributedString(
        localized: "On \(AttributedString.namePlace), open **Echo’s menu** in the menu bar.",
        comment: "The page of a Mac that isn't sharing: the first step there; the words in ** are bold"
      )
      .naming(name.inSentence),
      AttributedString(
        localized: "Turn on **\(shareThisMac)**.",
        comment: "The page of a Mac that isn't sharing: the second step there; the words in ** are bold"
      ),
    ]
  }

  static let watch = String(
    localized: "Watch",
    comment: "The home's card of the Mac opened last, and a Mac's page: the button that opens it"
  )

  static func watch(_ name: String) -> String {
    String(localized: "Watch \(name)", comment: "Home: VoiceOver’s name for the button that says Watch")
  }

  static let control = String(
    localized: "Control",
    comment: """
      The home’s card of the Mac opened last, and a Mac’s page, with Start in Control on: the button that opens it and \
      controls it
      """
  )

  static func control(_ name: String) -> String {
    String(
      localized: "Control \(name)",
      comment: "Home: VoiceOver's name for the button that says Control"
    )
  }

  /// The button that opens a Mac, on the home's card and on the Mac's page.
  ///
  /// - Parameters:
  ///   - name: The Mac's name.
  ///   - controls: Whether every Mac opens controlled.
  /// - Returns: Its words, its name for VoiceOver and its symbol.
  static func opens(_ name: String, controls: Bool) -> (words: String, spoken: String, symbol: String) {
    controls ? (control, control(name), "cursorarrow") : (watch, watch(name), "eye")
  }

  static func checkThese(_ name: String) -> String {
    String(
      localized: "Check these on \(name)",
      comment: "Home: on the card of a Mac that didn't answer, over the things to check on it"
    )
  }

  static func turnSharingOn(_ name: String) -> String {
    String(
      localized: "On \(name), turn on \(SettingLabelWords.shareThisMac) in Echo’s menu, then try again.",
      comment: "Home: on the card of a Mac there but not sharing"
    )
  }

  static func detailsOf(_ name: String) -> String {
    String(localized: "Details of \(name)", comment: "VoiceOver: the info button at the end of a Mac’s row")
  }

  static let macsShowHere = String(
    localized: "Your devices show here once you pair one.",
    comment: "Home with no Mac yet, beside the page that says how to add one: what the list will hold"
  )
  static let otherWays = String(
    localized: "Other Ways to Add a Device",
    comment: "Under Scan Code on the home with no Mac; opens the page to add a Mac"
  )
  static let showsDetails = String(
    localized: "Shows its details.",
    comment: "VoiceOver: what a tap does on the row of a Mac that can't be opened now"
  )
  static let showsWhereItStands = String(
    localized: "Shows where it stands.",
    comment: "VoiceOver: what a tap does on the row of a Mac being opened"
  )

  static func firstMacDetail(_ here: Here) -> String {
    switch here {
    case .mac, .iPad:
      String(
        localized: "Pair once, then see and use it from this iPad.",
        comment: "iPad: the home, under Add your first device"
      )
    case .iPhone:
      String(
        localized: "Pair once, then see and use it from this iPhone.",
        comment: "iPhone: the home, under Add your first device"
      )
    }
  }

  /// The second step: choosing Pair iPhone or iPad on the Mac and scanning its code, where this device can scan, or
  /// pairing here with a Mac Echo finds or by its Tailscale name, where it can't.
  ///
  /// - Parameter scans: Whether this device can scan the Mac's code.
  /// - Returns: The step, the names of what to choose on the Mac in bold.
  static func pair(scans: Bool) -> AttributedString {
    if scans {
      AttributedString(
        localized: "Choose **\(SettingLabelWords.pairIPhoneOrIPad)**, then scan the code it shows.",
        comment: "Home, while this device knows no Mac: the second step on the Mac; the words in ** are bold"
      )
    } else {
      AttributedString(
        localized: "Back here, pair it from the devices Echo finds, or type its Tailscale name.",
        comment: "Home, while this device can't scan and knows no Mac: the second step, done on this device"
      )
    }
  }

  /// How a Mac is reached, after its state in a line: "Tailscale" or "this network".
  static func reached(_ route: MacRoute) -> String {
    switch route {
    case .tailnet: String(localized: "Tailscale", comment: "Home: after a Mac’s state, a Mac reached over Tailscale")
    case .network:
      String(localized: "this network", comment: "Home: after a Mac’s state, a Mac found on the local network")
    }
  }

  /// How a Mac is reached, as VoiceOver and the Mac's page say it: "over Tailscale" or "on this network".
  static func reachedInWords(_ route: MacRoute) -> String {
    switch route {
    case .tailnet:
      String(localized: "over Tailscale", comment: "A Mac’s page and VoiceOver: after its state, how it is reached")
    case .network:
      String(localized: "on this network", comment: "A Mac’s page and VoiceOver: after its state, how it is reached")
    }
  }

  /// A line: a state, then what follows it past a middle dot, if anything does.
  ///
  /// - Parameters:
  ///   - state: Where the Mac or the visit stands.
  ///   - more: How it is reached or when it was last opened; nil for the state alone.
  /// - Returns: "Sharing · Tailscale", or "Sharing".
  static func line(_ state: String, then more: String?) -> String {
    guard let more else {
      return state
    }
    return String(
      localized: "\(state) · \(more)",
      comment: "Home: a Mac's line, its state, then how it is reached or when it was last opened"
    )
  }

  /// What VoiceOver says of a Mac: its name, then its line with a comma where the line shows a dot.
  ///
  /// - Parameters:
  ///   - name: The Mac's name.
  ///   - state: Where the Mac or the visit stands.
  ///   - more: How it is reached or when it was last opened; nil for the state alone.
  /// - Returns: "Studio. Sharing, over Tailscale."
  static func spoken(_ name: String, _ state: String, then more: String?) -> String {
    guard let more else {
      return String(localized: "\(name). \(state).", comment: "VoiceOver: a Mac on the home, its name and its state")
    }
    return String(
      localized: "\(name). \(state), \(more).",
      comment: "VoiceOver: a Mac on the home, its name, its state, then how it is reached or when it was last opened"
    )
  }

  /// What VoiceOver says a tap on a row does.
  ///
  /// - Parameters:
  ///   - tap: What the tap does.
  ///   - name: The Mac's name.
  /// - Returns: "Opens Studio.", "Switches to Studio.", "Pairs with Studio.", or that it shows the Mac's details or
  ///   where its visit stands.
  static func hint(_ tap: HomeTap, name: String) -> String {
    switch tap {
    case .switchTo:
      String(localized: "Switches to \(name).", comment: "VoiceOver: what a tap does on a Mac’s row, beside a visit")
    case .pair:
      String(localized: "Pairs with \(name).", comment: "VoiceOver: what a tap does on the row of a Mac never paired")
    case .open:
      String(localized: "Opens \(name).", comment: "VoiceOver: what a tap does on the row of a Mac that can open")
    case .page, .nameFirst:
      showsDetails
    case .busy:
      showsWhereItStands
    }
  }

  static func disconnect(_ name: String) -> String {
    String(
      localized: "Disconnect from \(name)",
      comment: "VoiceOver: the button on the card of the Mac open here that leaves it"
    )
  }

  static func shows(_ name: String) -> String {
    String(localized: "Shows \(name).", comment: "VoiceOver: what a tap does on the card of the Mac open here")
  }
}
