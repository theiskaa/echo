import EchoUI
import Foundation

/// The keys row's words: what its keys show, and what VoiceOver reads for them. Glyphs, as ⌘ and ⌦, aren't words.
nonisolated enum KeyRowWords {
  static let escFace = String(
    localized: "esc",
    comment: "Keys row: the face of the Escape key, as a Mac prints it"
  )
  static let tabFace = String(
    localized: "tab",
    comment: "Keys row: the face of the Tab key, as a Mac prints it"
  )
  static let spaceFace = String(localized: "space", comment: "Keys row: the face of the Space key")
  static let returnFace = String(localized: "return", comment: "Keys row: the face of the Return key")
  static let space = String(localized: "Space", comment: "Keys row, VoiceOver: the Space key")
  static let returnKey = String(localized: "Return", comment: "Keys row, VoiceOver: the Return key")
  static let delete = String(localized: "Delete", comment: "Keys row, VoiceOver: the ⌫ key, which deletes back")
  static let desktopLeft = String(
    localized: "Desktop on the Left",
    comment: "Keys row: the key that moves the Mac to its desktop on the left"
  )
  static let desktopRight = String(
    localized: "Desktop on the Right",
    comment: "Keys row: the key that moves the Mac to its desktop on the right"
  )
  static let lookUp = String(
    localized: "Look Up",
    comment: "Keys row: the key that looks up the word under the Mac's pointer; macOS's own name"
  )
  static let customize = String(
    localized: "Customize Keys",
    comment: "Keys row: the last key of More's tray, which opens the page where the person arranges the row's keys"
  )
  static let scrollTip = String(
    localized: "Swipe these keys for more.",
    comment: "Keys row: the tip, shown once, that the keys in the middle of the row scroll sideways"
  )
  static let homeFace = String(localized: "home", comment: "Keys row: the face of the Home key")
  static let endFace = String(localized: "end", comment: "Keys row: the face of the End key")
  static let pageUpFace = String(localized: "page up", comment: "Keys row: the face of the Page Up key")
  static let pageDownFace = String(localized: "page down", comment: "Keys row: the face of the Page Down key")
  static let escape = String(localized: "Escape", comment: "Keys row, VoiceOver: the Escape key")
  static let tab = String(localized: "Tab", comment: "Keys row, VoiceOver: the Tab key")
  static let control = String(localized: "Control", comment: "Keys row, VoiceOver: the Control key")
  static let option = String(localized: "Option", comment: "Keys row, VoiceOver: the Option key")
  static let command = String(localized: "Command", comment: "Keys row, VoiceOver: the Command key")
  static let shift = String(localized: "Shift", comment: "Keys row, VoiceOver: the Shift key")
  static let left = String(localized: "Left Arrow", comment: "Keys row, VoiceOver: the left arrow key")
  static let right = String(localized: "Right Arrow", comment: "Keys row, VoiceOver: the right arrow key")
  static let up = String(localized: "Up Arrow", comment: "Keys row, VoiceOver: the up arrow key")
  static let down = String(localized: "Down Arrow", comment: "Keys row, VoiceOver: the down arrow key")
  static let arrows = String(
    localized: "Arrows",
    comment: "Keys row, VoiceOver: one key for the four arrows, pressed by sliding; its actions are the arrows"
  )
  static let pointing = String(
    localized: "Pointing",
    comment: "Keys row, VoiceOver: the key that switches how fingers point at the Mac, by touch or as a trackpad"
  )
  static let showKeyboard = String(
    localized: "Show Keyboard",
    comment: "Keys row, VoiceOver: the key that brings up the soft keyboard"
  )
  static let hideKeyboard = String(
    localized: "Hide Keyboard",
    comment: "Keys row, VoiceOver: the key that puts the soft keyboard away while it shows"
  )
  static let more = String(localized: "More Keys", comment: "Keys row, VoiceOver: opens the tray of more keys")
  static let moreFace = String(
    localized: "more",
    comment: "Keys row: the face of More, which opens the tray of more keys, set small as esc and tab are"
  )
  static let paste = String(localized: "Paste", comment: "Keys row, VoiceOver: pastes what was copied here on the Mac")
  static let pasteTip = String(
    localized: "To paste without being asked, set Paste from Other Apps to Allow in Settings › Echo.",
    comment: "Keys row: the tip the first time Paste is used; Settings › Echo is Echo's page in the system's Settings"
  )
  static let openSettings = String(
    localized: "Open Settings",
    comment: "Keys row: the paste tip's button, which opens Echo's page in the system's Settings"
  )
  static let forwardDelete = String(localized: "Forward Delete", comment: "Keys row, VoiceOver: the ⌦ key")
  static let home = String(localized: "Home", comment: "Keys row, VoiceOver: the Home key")
  static let end = String(localized: "End", comment: "Keys row, VoiceOver: the End key")
  static let pageUp = String(localized: "Page Up", comment: "Keys row, VoiceOver: the Page Up key")
  static let pageDown = String(localized: "Page Down", comment: "Keys row, VoiceOver: the Page Down key")
  static let switchApps = String(
    localized: "Switch Apps",
    comment: "Keys row, VoiceOver: sends ⌘Tab to the Mac and holds ⌘ while the Mac's switcher shows"
  )
  static let spotlight = String(
    localized: "Spotlight",
    comment: "Keys row, VoiceOver: opens the Mac's Spotlight, as ⌘Space there"
  )
  static let off = String(localized: "Off", comment: "Keys row, VoiceOver: a modifier that is up")
  static let once = String(
    localized: "On for the next key",
    comment: "Keys row, VoiceOver: a modifier held for the next key, click or scroll, then let go"
  )
  static let locked = String(
    localized: "Locked",
    comment: "Keys row, VoiceOver: a modifier held until it is tapped again"
  )
  static let held = String(localized: "Held", comment: "Keys row, VoiceOver: a modifier a finger holds down")

  /// The tip when a character typed wasn't sent, as with the modifiers on it would lock the Mac or log out of it.
  ///
  /// - Parameters:
  ///   - cut: What it would have done.
  ///   - keys: The modifiers on, as macOS writes them: "⌃⌘".
  ///   - mac: The Mac's name.
  /// - Returns: The tip's words.
  static func cutOff(_ cut: TextSending.CutOff, keys: String, mac: String) -> String {
    switch cut {
    case .locks:
      String(
        localized: "With \(keys) on, this would lock \(mac)'s screen.",
        comment: "Keys row: the tip when a letter typed wasn't sent, as with these modifiers on it locks the Mac"
      )
    case .logsOut:
      String(
        localized: "With \(keys) on, this would log out of \(mac).",
        comment: "Keys row: the tip when a letter typed wasn't sent, as with these modifiers on it logs out of the Mac"
      )
    }
  }

  static func function(_ number: Int) -> String {
    String(localized: "F\(number)", comment: "Keys row: a function key, F1 to F19, on its face and to VoiceOver")
  }

  static let touch = String(
    localized: "Touch",
    comment: "Keys row, VoiceOver: the value of Pointing while a tap clicks where it lands"
  )
  static let trackpad = String(
    localized: "Trackpad",
    comment: "Keys row, VoiceOver: the value of Pointing while one finger moves a pointer, as on a laptop's trackpad"
  )
  static let missionControl = String(
    localized: "Mission Control",
    comment: "Keys row: More's key that opens or closes the Mac's Mission Control; macOS's own name"
  )
  static let appWindows = String(
    localized: "App Windows",
    comment: "Keys row: More's key that shows the windows of the app in front on the Mac, as App Exposé"
  )
  static let showDesktop = String(
    localized: "Show Desktop",
    comment: "Keys row: More's key that shows the Mac's desktop; macOS's own name"
  )
  static let apps = String(
    localized: "Apps",
    comment: "Keys row: More's key that opens the Mac's Apps, which shows every app; macOS's own name"
  )
  static let notificationCenter = String(
    localized: "Notification Center",
    comment: "Keys row: More's key that opens or closes the Mac's Notification Center; macOS's own name"
  )

  /// What VoiceOver reads of a key after a pause: what the mode does, and the gesture that does a system action.
  ///
  /// - Returns: The hint; nil for a key that needs none.
  static func hint(_ key: KeyRowKey) -> String? {
    switch key {
    case .mode:
      String(
        localized: "Touch clicks where you tap. Trackpad moves the pointer with one finger.",
        comment: "Keys row, VoiceOver: the hint of Pointing, which switches between Touch and Trackpad"
      )
    case .missionControl:
      String(
        localized: "Or swipe up with three fingers",
        comment: "Keys row, VoiceOver: the hint of Mission Control, the gesture that does the same"
      )
    case .appWindows:
      String(
        localized: "Or swipe down with three fingers",
        comment: "Keys row, VoiceOver: the hint of App Windows, the gesture that does the same"
      )
    case .notificationCenter:
      String(
        localized: "Or swipe in from the right edge with two fingers",
        comment: "Keys row, VoiceOver: the hint of Notification Center, the gesture that does the same"
      )
    default:
      nil
    }
  }

  static let trayShown = String(
    localized: "Shown",
    comment: "Keys row, VoiceOver: the value of More Keys while its tray of keys is open above the row"
  )
  static let trayHidden = String(
    localized: "Hidden",
    comment: "Keys row, VoiceOver: the value of More Keys while its tray of keys is closed"
  )

  static let send = String(localized: "Send", comment: "Typing strip: sends the text waiting there to the Mac")
  static let sendAndReturn = String(
    localized: "Send and Return",
    comment: "Typing strip, VoiceOver: sends the text waiting there to the Mac, then Return"
  )
  static let clear = String(
    localized: "Clear",
    comment: "Typing strip: empties the text waiting there, sending nothing"
  )
  static let typingPaused = String(
    localized: "The picture is paused. What you type waits here.",
    comment: "Typing strip: the note while the picture is paused, so typed text waits there rather than being lost"
  )

  static func mayNotHaveReached(_ name: String) -> String {
    String(
      localized: "This may not have reached \(name).",
      comment: "Typing strip: the note on text sent just before the picture paused; the name is the Mac's"
    )
  }
}
