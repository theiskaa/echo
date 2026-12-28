import EchoModel
import Foundation

/// The words of the menu named for the visited Mac, on a Mac and on iOS alike, and of the Mac's commands wherever they
/// show: that menu, the panel over the pad, the keys row and the list of every key.
package enum MacMenuWords {
  package static let switchApps = String(
    localized: "Switch Apps",
    comment: "Menu named for the Mac: sends ⌘Tab there, which this device keeps"
  )
  package static let spotlight = String(
    localized: "Spotlight",
    comment: "Menu named for the Mac: sends ⌘Space there, which this device keeps"
  )
  package static let watching = String(
    localized: "Take control to use these",
    comment: "Menu named for the Mac: why its commands are greyed out while watching"
  )
  package static let watchOnly = String(
    localized: "The other device lets you only watch",
    comment: "Menu named for the Mac: why its commands are greyed out where it lets this device only watch"
  )
  package static let needsAccessibility = String(
    localized: "Turn on Accessibility for Echo on the other device",
    comment: "Menu named for the Mac: why its commands are greyed out until Accessibility is on for Echo there"
  )
  package static let paused = String(
    localized: "Waiting for the picture",
    comment: """
      Menu named for the Mac, and Actions: why its commands are greyed out while the picture is paused or not yet shown
      """
  )
  package static let covered = String(
    localized: "Go back to the picture to use these",
    comment: "Menu named for the Mac: why its commands are greyed out while Settings covers the picture"
  )
  package static let holding = String(
    localized: "Let go of the keys to use these",
    comment: "Menu named for the Mac: why its commands are greyed out while a key sent to the Mac is still held"
  )
  package static let recording = String(
    localized: "Not while a shortcut is recorded",
    comment: "Menu named for the Mac: why its commands are greyed out while Settings records a shortcut"
  )

  /// A command's name, as a Mac's menus name it.
  ///
  /// - Parameter command: The command.
  /// - Returns: Its name.
  package static func command(_ command: MacCommand) -> String {
    switch command {
    case .undo: String(localized: "Undo", comment: "The Mac's command, ⌘Z")
    case .redo: String(localized: "Redo", comment: "The Mac's command, ⇧⌘Z")
    case .cut: String(localized: "Cut", comment: "The Mac's command, ⌘X")
    case .copy: String(localized: "Copy", comment: "The Mac's command, ⌘C")
    case .paste: String(localized: "Paste", comment: "The Mac's command, ⌘V")
    case .selectAll: String(localized: "Select All", comment: "The Mac's command, ⌘A")
    case .find: String(localized: "Find", comment: "The Mac's command, ⌘F")
    case .save: String(localized: "Save", comment: "The Mac's command, ⌘S")
    case .newTab: String(localized: "New Tab", comment: "The Mac's command, ⌘T")
    case .closeWindow:
      String(
        localized: "Close Tab or Window",
        comment: "The Mac's command, ⌘W, which closes a tab where there are tabs"
      )
    case .minimize: String(localized: "Minimize", comment: "The Mac's command, ⌘M")
    case .hideApp: String(localized: "Hide App", comment: "The Mac's command, ⌘H")
    case .commandB:
      String(
        localized: "Send ⌘B",
        comment: "The Mac's command, ⌘B, named by its keys: Bold in one app, Build in another"
      )
    case .quitApp: String(localized: "Quit App", comment: "The Mac's command, ⌘Q")
    case .switchApp: String(localized: "Switch App", comment: "The Mac's command, ⌘Tab once")
    case .screenshot:
      String(localized: "Screenshot", comment: "The Mac's command that takes a picture of part of its screen, ⇧⌘4")
    case .screenshotToolbar:
      String(
        localized: "Screenshot Toolbar",
        comment: "The Mac's command that opens its toolbar for screenshots and screen recording, ⇧⌘5"
      )
    }
  }
}
