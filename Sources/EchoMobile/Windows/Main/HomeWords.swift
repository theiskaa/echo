import EchoFront
import EchoLink
import EchoUI
import Foundation

/// The home's words on iOS: its headings, its hint, what it says with no Mac, a row's and the open card's line,
/// and what VoiceOver says of each. A Mac's state is said as the Mac's window says it (``MacWords``).
enum HomeWords {
  // The app's name, the same in every language.
  static let title = "Echo"
  static let openNow = String(localized: "Open now", comment: "Home: the heading over the Mac a visit is open to")
  static let all = String(localized: "All", comment: "Home: the heading over the other Macs, while one is open")
  static let details = String(localized: "Details", comment: "Home: in a paired Mac's menu; shows the Mac's page")
  static let hint = String(
    localized: "Hold a Mac to rename it, see its details or forget it.",
    comment: "Home: under the list of Macs, once one is paired"
  )
  static let firstMac = String(
    localized: "Add your first Mac",
    comment: "Home: its title while this device knows no Mac"
  )
  static let turnOnSharing = AttributedString(
    localized: "On your Mac, open **Echo's menu** in the menu bar and turn on **Share this Mac**.",
    comment: "Home, while this device knows no Mac: the first step on the Mac; the words in ** are bold"
  )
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
    comment: "VoiceOver: what a tap does on the row of a Mac being opened, or one whose visit ended"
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
    case .open, .check:
      String(localized: "Opens \(name).", comment: "VoiceOver: what a tap does on the row of a Mac that can open")
    case .page:
      showsDetails
    case .ended, .busy:
      showsWhereItStands
    }
  }

  static func shows(_ name: String) -> String {
    String(localized: "Shows \(name).", comment: "VoiceOver: what a tap does on the card of the Mac open here")
  }
}
