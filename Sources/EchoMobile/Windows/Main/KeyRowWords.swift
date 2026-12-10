import Foundation

/// The keys row's words: what its keys show, and what VoiceOver reads for them. Glyphs, as ⌘ and ⌦, aren't words.
nonisolated enum KeyRowWords {
  static let escFace = String(
    localized: "esc",
    comment: "iPad keys row: the face of the Escape key, as a Mac prints it"
  )
  static let tabFace = String(
    localized: "tab",
    comment: "iPad keys row: the face of the Tab key, as a Mac prints it"
  )
  static let homeFace = String(localized: "home", comment: "iPad keys row: the face of the Home key")
  static let endFace = String(localized: "end", comment: "iPad keys row: the face of the End key")
  static let pageUpFace = String(localized: "page up", comment: "iPad keys row: the face of the Page Up key")
  static let pageDownFace = String(localized: "page down", comment: "iPad keys row: the face of the Page Down key")
  static let escape = String(localized: "Escape", comment: "iPad keys row, VoiceOver: the Escape key")
  static let tab = String(localized: "Tab", comment: "iPad keys row, VoiceOver: the Tab key")
  static let control = String(localized: "Control", comment: "iPad keys row, VoiceOver: the Control key")
  static let option = String(localized: "Option", comment: "iPad keys row, VoiceOver: the Option key")
  static let command = String(localized: "Command", comment: "iPad keys row, VoiceOver: the Command key")
  static let shift = String(localized: "Shift", comment: "iPad keys row, VoiceOver: the Shift key")
  static let left = String(localized: "Left Arrow", comment: "iPad keys row, VoiceOver: the left arrow key")
  static let right = String(localized: "Right Arrow", comment: "iPad keys row, VoiceOver: the right arrow key")
  static let up = String(localized: "Up Arrow", comment: "iPad keys row, VoiceOver: the up arrow key")
  static let down = String(localized: "Down Arrow", comment: "iPad keys row, VoiceOver: the down arrow key")
  static let arrows = String(
    localized: "Arrows",
    comment: "iPad keys row, VoiceOver: one key for the four arrows, pressed by sliding; its actions are the arrows"
  )
  static let paste = String(localized: "Paste", comment: "iPad keys row: the system's paste button")
  static let more = String(localized: "More Keys", comment: "iPad keys row, VoiceOver: steps to the row's next page")
  static let forwardDelete = String(localized: "Forward Delete", comment: "iPad keys row, VoiceOver: the ⌦ key")
  static let home = String(localized: "Home", comment: "iPad keys row, VoiceOver: the Home key")
  static let end = String(localized: "End", comment: "iPad keys row, VoiceOver: the End key")
  static let pageUp = String(localized: "Page Up", comment: "iPad keys row, VoiceOver: the Page Up key")
  static let pageDown = String(localized: "Page Down", comment: "iPad keys row, VoiceOver: the Page Down key")
  static let switchApps = String(
    localized: "Switch Apps",
    comment: "iPad keys row, VoiceOver: sends ⌘Tab to the Mac and holds ⌘ while the Mac's switcher shows"
  )
  static let spotlight = String(
    localized: "Spotlight",
    comment: "iPad keys row, VoiceOver: opens the Mac's Spotlight, as ⌘Space there"
  )
  static let off = String(localized: "Off", comment: "iPad keys row, VoiceOver: a modifier that is up")
  static let once = String(
    localized: "On for the next key",
    comment: "iPad keys row, VoiceOver: a modifier held for the next key, click or scroll, then let go"
  )
  static let locked = String(
    localized: "Locked",
    comment: "iPad keys row, VoiceOver: a modifier held until it is tapped again"
  )
  static let held = String(localized: "Held", comment: "iPad keys row, VoiceOver: a modifier a finger holds down")

  static func function(_ number: Int) -> String {
    String(localized: "F\(number)", comment: "iPad keys row: a function key, F1 to F12, on its face and to VoiceOver")
  }

  static func page(_ page: Int, of pages: Int) -> String {
    String(
      localized: "Page \(page) of \(pages)",
      comment: "iPad keys row, VoiceOver: the value of More Keys, which of the row's pages shows"
    )
  }
}
