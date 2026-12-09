import Foundation

/// The main menu's words.
enum MainMenuWords {
  static let edit = String(localized: "Edit", comment: "Main menu")
  static let copy = String(localized: "Copy", comment: "Main menu: Edit")
  static let paste = String(localized: "Paste", comment: "Main menu: Edit")
  static let selectAll = String(localized: "Select All", comment: "Main menu: Edit")
  static let takeControl = String(
    localized: "Take Control",
    comment: "Main menu: View, the control shortcut while watching"
  )
  static let giveBack = String(
    localized: "Give Back Control",
    comment: "Main menu: View, the control shortcut while controlling"
  )
  static let about = String(localized: "About Echo", comment: "Main menu: Echo")
  static let hide = String(localized: "Hide Echo", comment: "Main menu: Echo")
  static let hideOthers = String(localized: "Hide Others", comment: "Main menu: Echo")
  static let showAll = String(localized: "Show All", comment: "Main menu: Echo")
  static let window = String(localized: "Window", comment: "Main menu")
  static let minimize = String(localized: "Minimize", comment: "Main menu: Window")
  static let close = String(localized: "Close", comment: "Main menu: Window")
  static let zoom = String(localized: "Zoom", comment: "Main menu: Window")
  static let bringAllToFront = String(localized: "Bring All to Front", comment: "Main menu: Window")
  static let enterFullScreen = String(localized: "Enter Full Screen", comment: "Main menu: View, ⌃⌘F")
}
