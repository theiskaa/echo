import Foundation

/// The main menu's words.
enum MainMenuWords {
  static let file = String(localized: "File", comment: "Main menu")
  static let close = String(localized: "Close", comment: "Main menu: File")
  static let edit = String(localized: "Edit", comment: "Main menu")
  static let undo = String(localized: "Undo", comment: "Main menu: Edit")
  static let redo = String(localized: "Redo", comment: "Main menu: Edit")
  static let cut = String(localized: "Cut", comment: "Main menu: Edit")
  static let copy = String(localized: "Copy", comment: "Main menu: Edit")
  static let paste = String(localized: "Paste", comment: "Main menu: Edit")
  static let selectAll = String(localized: "Select All", comment: "Main menu: Edit")
  static let about = String(localized: "About Echo", comment: "Main menu: Echo")
  static let hide = String(localized: "Hide Echo", comment: "Main menu: Echo")
  static let hideOthers = String(localized: "Hide Others", comment: "Main menu: Echo")
  static let showAll = String(localized: "Show All", comment: "Main menu: Echo")
  static let window = String(localized: "Window", comment: "Main menu")
  static let minimize = String(localized: "Minimize", comment: "Main menu: Window")
  static let zoom = String(localized: "Zoom", comment: "Main menu: Window")
  static let bringAllToFront = String(localized: "Bring All to Front", comment: "Main menu: Window")
  static let help = String(localized: "Help", comment: "Main menu")
  static let userGuide = String(localized: "Echo User Guide", comment: "Main menu: Help; opens the guide on the web")
  static let support = String(
    localized: "Echo Support",
    comment: "Main menu: Help; opens the page on getting help on the web"
  )
  static let enterFullScreen = String(localized: "Enter Full Screen", comment: "Main menu: View, ⌃⌘F")
}
