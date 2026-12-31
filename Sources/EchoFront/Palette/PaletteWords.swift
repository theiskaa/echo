import EchoModel
import Foundation

/// The command palette's words: its title, its search field, its sections, the rows only it has, why a row can't run
/// now, and how a keyboard drives it.
package enum PaletteWords {
  package static let title = String(
    localized: "Actions",
    comment: "Command palette: its title, and the name of the button, the key and the menu item that open it"
  )
  package static let prompt = String(localized: "Search Actions", comment: "Command palette: the search field")

  /// The search field where the Mac visited also says what it can open.
  package static func prompt(with name: String) -> String {
    String(
      localized: "Search Actions and \(name)",
      comment: "Command palette: the search field, which also finds the named Mac's windows, apps and commands"
    )
  }

  package static let close = String(localized: "Close", comment: "Command palette: the round button that closes it")
  package static let clear = String(localized: "Clear", comment: "Command palette: empties the search field")
  package static let files = String(localized: "Files", comment: "Command palette: the section that sends files")
  package static let visit = String(
    localized: "This visit",
    comment: "Command palette: the section of what the open Mac's visit does"
  )
  package static let echo = String(localized: "Echo", comment: "Command palette: the section of Echo’s own items")
  package static let recent = String(
    localized: "Recent",
    comment: "Command palette: the section of the actions run lately, first while nothing is typed"
  )

  /// The section of the Mac's windows and apps, first after Recent.
  package static func on(_ name: String) -> String {
    String(
      localized: "On \(name)",
      comment: "Command palette: the section of the windows and apps on the named Mac, shown while nothing is typed"
    )
  }

  package static let sendFiles = String(
    localized: "Send Files…",
    comment: "Command palette: picks files to send to where the other Mac's pointer is"
  )
  package static let sendPhotos = String(
    localized: "Send Photos…",
    comment: "Command palette: picks photos to send to where the other Mac's pointer is"
  )
  package static let gestures = String(
    localized: "Gestures",
    comment: "Command palette: shows the gestures on the Mac's picture, as Help › Gestures does"
  )
  package static let openAnother = String(
    localized: "Open Another Device…",
    comment: "Command palette: shows the list of Macs, to open another"
  )
  package static func noMatch(_ query: String) -> String {
    String(
      localized: "Nothing matches “\(query)”",
      comment: "Command palette: in place of the list when nothing matches what was typed"
    )
  }
  /// A window, an app or a menu command there that didn't open.
  static func notOpened(_ title: String, on name: String) -> String {
    String(
      localized: "“\(title)” didn’t open on \(name). It may have closed, or can’t be used right now.",
      comment: "Viewer: a window, app or menu command chosen in the palette didn’t open there; its name, then the Mac’s"
    )
  }
  /// How a hardware keyboard drives it, as keys at its foot, in order.
  package static let hints = [
    PaletteHint(
      word: String(localized: "Run", comment: "Command palette: the foot, what Return does, beside its key"),
      keys: "↩\u{FE0E}"
    ),
    PaletteHint(
      word: String(localized: "Close", comment: "Command palette: the foot, what Esc does, beside its key"),
      keys: "esc"
    ),
    PaletteHint(
      word: String(
        localized: "While controlling",
        comment: "Command palette: the foot, beside the key that opens it while the keys go to the other Mac"
      ),
      keys: PaletteShortcut.menuControlling.shown
    ),
  ]

  /// The way to add a Mac, by the name its menu item has there.
  package static func addMac(_ here: Here) -> String {
    switch here {
    case .mac: MacWords.pair
    case .iPad, .iPhone: MacWords.addMac
    }
  }

  package static func bring(_ name: String) -> String {
    String(
      localized: "Bring What \(name) Copied",
      comment: "Command palette: brings here what was copied on the other Mac"
    )
  }

  package static func show(_ display: String) -> String {
    String(localized: "Show \(display)", comment: "Command palette: shows another of the Mac’s displays, by its name")
  }

  package static func asking(_ name: String) -> String {
    String(
      localized: "Asking \(name) for what was copied…",
      comment: "Viewer: Bring What … Copied waits for the other Mac to send what was copied there"
    )
  }

  package static func nothingNew(_ name: String) -> String {
    String(
      localized: "Nothing new came from \(name).",
      comment: """
        Viewer: Bring What … Copied brought nothing, as nothing was copied on the other Mac since the last look, or what \
        was can’t be sent
        """
    )
  }

  package static let openToSendFiles = String(
    localized: "Open a device to send files",
    comment: "Command palette: why Send Files… can't run with no Mac open"
  )
  package static let openToSendPhotos = String(
    localized: "Open a device to send photos",
    comment: "Command palette: why Send Photos… can't run with no Mac open"
  )
  package static let openToUseFiles = String(
    localized: "Open a device to send files or photos",
    comment: "Command palette: under Files, once, why none of its rows can run with no Mac open"
  )

  package static func lettingIn(_ name: String) -> String {
    String(
      localized: "Once \(name) lets you in",
      comment: "Command palette: why a row can't run before the other Mac let this device in"
    )
  }

  package static func reconnects(_ name: String) -> String {
    String(
      localized: "Back when \(name) reconnects",
      comment: "Command palette: why a row can't run while the link to the other Mac is tried again"
    )
  }

  package static func watchOnly(_ name: String) -> String {
    String(
      localized: "\(name) lets you watch, not control",
      comment: "Command palette: why a row that needs control can't run where the other Mac allowed watching only"
    )
  }

  package static func needsAccessibility(_ name: String) -> String {
    String(
      localized: "Turn on Accessibility for Echo on \(name)",
      comment: "Command palette: why a row that needs control can't run until the other Mac allows Echo to control it"
    )
  }
}
