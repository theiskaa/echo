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
    localized: "Other Macs",
    comment: "Home: the heading over the paired Macs under the card"
  )
  static let nearby = String(
    localized: "Nearby",
    comment: "Home: the heading over the Macs found nearby and never paired"
  )
  static let details = String(localized: "Details", comment: "Home: in a paired Mac's menu; shows the Mac's page")
  static let more = String(
    localized: "More",
    comment: "VoiceOver: the button on the card of the Mac opened last that opens its menu"
  )
  static let ready = String(localized: "Ready", comment: "Home: a Mac's state, sharing and ready to open")
  static let sharingOff = String(
    localized: "Sharing is off",
    comment: "Home: a Mac's state, there but with Share this Mac off"
  )
  static let notThePairedMac = String(
    localized: "Not the Mac you paired",
    comment: "Home: a Mac's state, answering at its address with another key"
  )
  static let notPaired = String(localized: "Not paired", comment: "Home: a Mac's state, found nearby, never paired")
  static let didntAnswer = String(
    localized: "Didn't answer just now",
    comment: "Home: a Mac's state, just after opening it found nothing answering"
  )
  static let tryAgain = String(
    localized: "Try Again",
    comment: "Home: the button on the card of a Mac that didn't answer, which opens it again"
  )
  static let checkAwake = String(
    localized: "It's awake and on power.",
    comment: "Home: on the card of a Mac that didn't answer, a thing to check on it"
  )
  static let checkSharing = String(
    localized: "Share this Mac is on in Echo's menu.",
    comment: "Home: on the card of a Mac that didn't answer, a thing to check on it"
  )
  static let checkTailscale = String(
    localized: "Away from home, Tailscale is on, on both.",
    comment: "Home: on the card of a Mac that didn't answer, a thing to check on it and here"
  )
  static let firstMac = String(
    localized: "Add your first Mac",
    comment: "Home: its title while this device knows no Mac"
  )
  static let turnOnSharing = AttributedString(
    localized: "On your Mac, open **Echo's menu** in the menu bar and turn on **Share this Mac**.",
    comment: "Home, while this device knows no Mac: the first step on the Mac; the words in ** are bold"
  )
  static func watch(_ name: String) -> String {
    String(localized: "Watch \(name)", comment: "Home: the button on the card of the Mac opened last; opens it")
  }

  static func checkIntro(_ name: String) -> String {
    String(
      localized: "It may be asleep, off, or not sharing. On \(name), check:",
      comment: "Home: on the card of a Mac that didn't answer, over the things to check on it"
    )
  }

  static func turnSharingOn(_ name: String) -> String {
    String(
      localized: "On \(name), turn on Share this Mac in Echo's menu, then try again.",
      comment: "Home: on the card of a Mac there but not sharing"
    )
  }

  static func detailsOf(_ name: String) -> String {
    String(localized: "Details of \(name)", comment: "VoiceOver: the info button at the end of a Mac's row")
  }

  /// When a Mac was last opened here, after its state: "opened just now", "opened 25 min ago", "opened 2 h ago" the
  /// same day, then "opened yesterday", "opened Tuesday", "opened 3 Dec". A number and its unit never part at a wrap.
  ///
  /// - Parameters:
  ///   - date: When it was last opened.
  ///   - now: The time now.
  ///   - calendar: The calendar, its time zone and locale, the words are in.
  /// - Returns: The words.
  static func opened(_ date: Date, now: Date, calendar: Calendar) -> String {
    guard calendar.isDate(date, inSameDayAs: now) else {
      return LastOpenedWords.short(date, now: now, calendar: calendar)
    }
    let minutes = max(0, Int(now.timeIntervalSince(date) / secondsInMinute))
    if minutes < 1 {
      return String(localized: "opened just now", comment: "Home: after a Mac's state, opened under a minute ago")
    }
    if minutes < minutesInHour {
      return String(
        localized: "opened \(minutes)\u{00A0}min ago",
        comment: "Home: after a Mac's state, opened this many minutes ago"
      )
    }
    return String(
      localized: "opened \(minutes / minutesInHour)\u{00A0}h ago",
      comment: "Home: after a Mac's state, opened this many hours ago, today"
    )
  }

  private static let secondsInMinute: TimeInterval = 60
  private static let minutesInHour = 60

  static let otherWays = String(
    localized: "Other ways to add a Mac",
    comment: "Under Scan Code on the home with no Mac, and under the scan sheet's camera; opens the page to add a Mac"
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
        comment: "iPad: the home, under Add your first Mac"
      )
    case .iPhone:
      String(
        localized: "Pair once, then see and use it from this iPhone.",
        comment: "iPhone: the home, under Add your first Mac"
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
        localized: "Choose **Pair iPhone or iPad**, then scan the code it shows.",
        comment: "Home, while this device knows no Mac: the second step on the Mac; the words in ** are bold"
      )
    } else {
      AttributedString(
        localized: "Back here, pair it from the Macs Echo finds, or type its Tailscale name.",
        comment: "Home, while this device can't scan and knows no Mac: the second step, done on this device"
      )
    }
  }

  /// How a Mac is reached, after its state in a line: "Tailscale" or "this network".
  static func reached(_ route: MacRoute) -> String {
    switch route {
    case .tailnet: String(localized: "Tailscale", comment: "Home: after a Mac's state, a Mac reached over Tailscale")
    case .network:
      String(localized: "this network", comment: "Home: after a Mac's state, a Mac found on the local network")
    }
  }

  /// How a Mac is reached, as VoiceOver and the Mac's page say it: "over Tailscale" or "on this network".
  static func reachedInWords(_ route: MacRoute) -> String {
    switch route {
    case .tailnet:
      String(localized: "over Tailscale", comment: "A Mac's page and VoiceOver: after its state, how it is reached")
    case .network:
      String(localized: "on this network", comment: "A Mac's page and VoiceOver: after its state, how it is reached")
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
      String(localized: "Switches to \(name).", comment: "VoiceOver: what a tap does on a Mac's row, beside a visit")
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

  static func shows(_ name: String) -> String {
    String(localized: "Shows \(name).", comment: "VoiceOver: what a tap does on the card of the Mac open here")
  }
}
