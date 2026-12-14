import EchoFront
import EchoUI
import Foundation

/// The keys row's words: what its keys show, and what VoiceOver reads for them. Symbols, as ⌘ and ⌦, aren't words.
nonisolated enum KeyRowWords {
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
    comment: "Keys row: opens the page where the person arranges the row's keys"
  )
  static let scrollTip = String(
    localized: "Swipe these keys for more.",
    comment: "Keys row: the tip, shown once, that the keys in the middle of the row scroll sideways"
  )
  static let commands = String(
    localized: "Commands",
    comment: "Keys row: the title of the panel of the Mac's commands that opens over the trackpad while ⌘ is held"
  )
  static let closeCommands = String(
    localized: "Close",
    comment: "Keys row: closes the panel of the Mac's commands without choosing one"
  )
  static let showCommands = String(
    localized: "Show Commands",
    comment: "Keys row, VoiceOver: ⌘'s action that opens the panel of the Mac's commands, as holding ⌘ does"
  )

  /// A command's name on the panel of the Mac's commands, as a Mac's menus name it.
  ///
  /// - Parameter command: The command.
  /// - Returns: Its name.
  static func command(_ command: MacCommand) -> String {
    switch command {
    case .undo: String(localized: "Undo", comment: "Keys row: the Mac's command on ⌘'s panel, ⌘Z")
    case .redo: String(localized: "Redo", comment: "Keys row: the Mac's command on ⌘'s panel, ⇧⌘Z")
    case .cut: String(localized: "Cut", comment: "Keys row: the Mac's command on ⌘'s panel, ⌘X")
    case .copy: String(localized: "Copy", comment: "Keys row: the Mac's command on ⌘'s panel, ⌘C")
    case .paste: String(localized: "Paste", comment: "Keys row: the Mac's command on ⌘'s panel, ⌘V")
    case .selectAll: String(localized: "Select All", comment: "Keys row: the Mac's command on ⌘'s panel, ⌘A")
    case .find: String(localized: "Find", comment: "Keys row: the Mac's command on ⌘'s panel, ⌘F")
    case .save: String(localized: "Save", comment: "Keys row: the Mac's command on ⌘'s panel, ⌘S")
    case .newTab: String(localized: "New Tab", comment: "Keys row: the Mac's command on ⌘'s panel, ⌘T")
    case .closeWindow: String(localized: "Close Window", comment: "Keys row: the Mac's command on ⌘'s panel, ⌘W")
    case .quitApp: String(localized: "Quit App", comment: "Keys row: the Mac's command on ⌘'s panel, ⌘Q")
    case .switchApp:
      String(localized: "Switch App", comment: "Keys row: the Mac's command on ⌘'s panel, ⌘Tab once")
    case .screenshot:
      String(
        localized: "Screenshot",
        comment: "Keys row: the Mac's command that takes a picture of part of its screen, ⇧⌘4"
      )
    }
  }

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
  static let showKeyboard = String(
    localized: "Show Keyboard",
    comment: "Keys row, VoiceOver: the key that brings up the soft keyboard"
  )
  static let hideKeyboard = String(
    localized: "Hide Keyboard",
    comment: "Keys row, VoiceOver: the key that puts the soft keyboard away while it shows"
  )
  static let more = String(
    localized: "More Keys",
    comment: "Keys row, VoiceOver: swaps the middle's keys for the favorites, the shortcut keys, or back"
  )
  static let allKeys = String(
    localized: "All Keys",
    comment: "Keys row: the key after the favorites that opens the list of every key and command, and the list's title"
  )
  static let favorites = String(
    localized: "Favorites",
    comment: "Keys row, All Keys: the person's favorites, the keys More swaps into the row"
  )
  static let commandKeys = String(
    localized: "Commands",
    comment: "Keys row, All Keys: the Mac's commands, Undo, Copy, Find and the like"
  )
  static let macKeys = String(
    localized: "Mac",
    comment: "Keys row, All Keys: the Mac's own keys, Spotlight, Mission Control and the like"
  )
  static let movingKeys = String(
    localized: "Moving",
    comment: "Keys row, All Keys: Forward Delete, Home, End, Page Up and Page Down"
  )
  static let functionKeys = String(localized: "Function Keys", comment: "Keys row, All Keys: F1 to F12")
  static let addFavorite = String(
    localized: "Add to Favorites",
    comment: "Keys row, All Keys: a key's menu, adds it to the keys More swaps into the row"
  )
  static let removeFavorite = String(
    localized: "Remove from Favorites",
    comment: "Keys row, All Keys: a key's menu, takes it off the keys More swaps into the row"
  )
  static let done = String(localized: "Done", comment: "Keys row, All Keys: closes the list of every key")
  static let paste = String(
    localized: "Paste",
    comment: "Keys row, VoiceOver: pastes what was copied on this device on the Mac"
  )
  static let pasteTip = String(
    localized: "To paste without being asked, set Paste from Other Apps to Allow in Settings › Echo.",
    comment: "Keys row: the tip the first time Paste is used; Settings › Echo is Echo's page in the system's Settings"
  )
  static let openSettings = String(
    localized: "Open Settings",
    comment: "Keys row: the paste tip's button, which opens Echo's page in the system's Settings"
  )

  static func pasteFrom(_ mac: String) -> String {
    String(
      localized: "Paste from \(mac)",
      comment: "Keys row: the button of the tip when Paste sent nothing, which pastes what the Mac's clipboard holds"
    )
  }

  /// Why the row's Paste sent nothing, saying the device whose copy it is.
  static func pasteMissed(_ miss: PasteMiss, here: Here) -> String {
    let phone = here == .iPhone
    switch miss {
    case .nothing:
      return phone
        ? String(
          localized: "Nothing copied on this iPhone to paste.",
          comment: "Keys row on an iPhone: the tip when Paste sent nothing, as no text is copied on the iPhone"
        )
        : String(
          localized: "Nothing copied on this iPad to paste.",
          comment: "Keys row: the tip when Paste sent nothing, as no text is copied on the iPad"
        )
    case .marked:
      return phone
        ? String(
          localized: "Its app marked the copy on this iPhone private, so Echo doesn't send it.",
          comment: "Keys row on an iPhone: the tip when Paste sent nothing, as the copy is a password or marked private"
        )
        : String(
          localized: "Its app marked the copy on this iPad private, so Echo doesn't send it.",
          comment: "Keys row: the tip when Paste sent nothing, as the copy is a password or marked private"
        )
    case .several:
      return phone
        ? String(
          localized: "The copy on this iPhone holds several things. Copy one at a time.",
          comment: "Keys row on an iPhone: the tip when Paste sent nothing, as several items are copied at once"
        )
        : String(
          localized: "The copy on this iPad holds several things. Copy one at a time.",
          comment: "Keys row: the tip when Paste sent nothing, as several items are copied at once"
        )
    case .unreadable:
      return String(
        localized: "Echo couldn't read your copy. Allow Paste from Other Apps in Settings › Echo.",
        comment: "Keys row: the tip when Paste sent nothing, as reading the copy wasn't allowed"
      )
    case .tooLong:
      return phone
        ? String(
          localized: "The copy on this iPhone is too long to send. Copy a smaller part.",
          comment: "Keys row on an iPhone: the tip when Paste sent nothing, as the copied text is over the limit"
        )
        : String(
          localized: "The copy on this iPad is too long to send. Copy a smaller part.",
          comment: "Keys row: the tip when Paste sent nothing, as the copied text is over the limit"
        )
    case .changed:
      return phone
        ? String(
          localized: "The copy on this iPhone changed while Echo read it. Paste again.",
          comment: "Keys row on an iPhone: the tip when Paste sent nothing, as something new was copied during the read"
        )
        : String(
          localized: "The copy on this iPad changed while Echo read it. Paste again.",
          comment: "Keys row: the tip when Paste sent nothing, as something new was copied during the read"
        )
    }
  }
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
    case .missionControl:
      String(
        localized: "Or swipe up with three fingers on the screen",
        comment: "Keys row, VoiceOver: the hint of Mission Control, the gesture that does the same"
      )
    case .appWindows:
      String(
        localized: "Or swipe down with three fingers on the screen",
        comment: "Keys row, VoiceOver: the hint of App Windows, the gesture that does the same"
      )
    case .notificationCenter:
      String(
        localized: "Or swipe in from the right edge with two fingers",
        comment: "Keys row, VoiceOver: the hint of Notification Center, the gesture that does the same"
      )
    case .command:
      String(
        localized: "Hold to show the Mac's commands",
        comment: "Keys row, VoiceOver: the hint of Command, which shows the Mac's commands while held"
      )
    case .switchApps:
      String(
        localized: "Hold, then slide on the trackpad to pick an app, and let go to switch",
        comment: "Keys row, VoiceOver: the hint of Switch Apps, held while a slide steps the Mac's app switcher"
      )
    case .paste:
      String(
        localized: "Pastes what you copied on this device, never the Mac's own copy",
        comment: "Keys row, VoiceOver: the hint of Paste, which sends this device's copy and pastes it on the Mac"
      )
    default:
      nil
    }
  }

  static let shortcutsShown = String(
    localized: "Shown",
    comment: "Keys row, VoiceOver: the value of More Keys while the favorites stand in the row's middle"
  )
  static let shortcutsHidden = String(
    localized: "Hidden",
    comment: "Keys row, VoiceOver: the value of More Keys while the person's own keys stand in the row's middle"
  )

  static let typingMode = String(localized: "Typing", comment: "Typing strip, VoiceOver: the choice of Live or Line")
  static let live = String(
    localized: "Live",
    comment: "Typing strip: each key goes to the Mac as it is typed"
  )
  static let line = String(
    localized: "Line",
    comment: "Typing strip: a line is written on this device, with corrections, and inserted on the Mac when asked"
  )
  static let insert = String(
    localized: "Insert",
    comment: "Typing row, VoiceOver: the ↑ circle, which puts the line or spoken words in on the Mac, with no Return"
  )
  static let insertAndReturn = String(
    localized: "Insert and Return",
    comment: "Typing row, VoiceOver: the ↩ circle, which puts the line or the spoken words in on the Mac, then Return"
  )
  static let insertHere = String(
    localized: "Insert Here",
    comment: "Typing strip, Line: puts the line in where the Mac's focus is now, which may have changed"
  )
  static let insertHereAndReturn = String(
    localized: "Insert Here and Return",
    comment: "Typing strip, Line: puts the line in where the Mac's focus is now, then presses Return"
  )

  /// What the line says while nothing is written in it.
  ///
  /// - Parameter name: The Mac's name.
  /// - Returns: The words.
  static func linePlaceholder(_ name: String) -> String {
    String(
      localized: "Line for \(name)",
      comment: "Typing strip, Line: shown while nothing is written yet; the name is the Mac's"
    )
  }
  static let typingPaused = String(
    localized: "The picture is paused. What you type waits here.",
    comment: "Typing strip: the note while the picture is paused, so typed text waits there rather than being lost"
  )

  /// Why the strip's text can't be sent as it is, and what to do.
  static func draftProblem(_ problem: TextSending.Problem) -> String {
    switch problem {
    case .lineBreak:
      String(
        localized: "Remove the line break ↵ to send. It would press Return partway.",
        comment: "Typing strip: the note when the text holds a line break, shown as ↵ in the text"
      )
    case .tab:
      String(
        localized: "Remove the tab ⇥ to send. It would press Tab partway.",
        comment: "Typing strip: the note when the text holds a tab, shown as ⇥ in the text"
      )
    case .picture:
      String(
        localized: "Remove the picture to send this as text.",
        comment: "Typing strip: the note when the text holds an image, which can't go as text"
      )
    case .unsendable:
      String(
        localized: "Remove the character that can't be sent to send the rest.",
        comment: "Typing strip: the note when the text holds a control character or one too long to send"
      )
    }
  }

  static func typedMoved(_ name: String) -> String {
    String(
      localized: "Where this goes on \(name) may have changed. Check before you send it.",
      comment: "Typing strip: the note when the Mac's focus moved since the text was typed; the name is the Mac's"
    )
  }

  static func typedHidden(_ name: String) -> String {
    String(
      localized: "Your typing is hidden while \(name) asks for a password, and won't go there.",
      comment: "Typing strip: the note while the Mac's field is a password field; the name is the Mac's"
    )
  }

  static func mayNotHaveReached(_ name: String, returned: Bool) -> String {
    returned
      ? String(
        localized: "May not have reached \(name). Return was asked for too.",
        comment: "Typing strip: under text sent just before the picture paused, with Return; the name is the Mac's"
      )
      : String(
        localized: "May not have reached \(name).",
        comment: "Typing strip: under text sent just before the picture paused; the name is the Mac's"
      )
  }

  static let edit = String(
    localized: "Edit",
    comment: "Typing strip: brings text that may not have reached the Mac back to send again, without its Return"
  )
  static let discard = String(
    localized: "Discard",
    comment: "Typing row: lets the words waiting there, or text that may not have reached the Mac, go, sent nowhere"
  )
}
