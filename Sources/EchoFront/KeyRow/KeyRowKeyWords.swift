import EchoModel
import Foundation

/// The keys row's keys in words: what each key shows, and what VoiceOver reads for it, on the row, in the list of every
/// key and in Customize Keys. Symbols, as ⌘ and ⌦, aren't words.
package enum KeyRowKeyWords {
  package static let space = String(localized: "Space", comment: "Keys row, VoiceOver: the Space key")

  package static let returnKey = String(localized: "Return", comment: "Keys row, VoiceOver: the Return key")

  package static let delete = String(localized: "Delete", comment: "Keys row, VoiceOver: the ⌫ key, which deletes back")

  package static let desktopLeft = String(
    localized: "Desktop on the Left",
    comment: "Keys row: the key that moves the Mac to its desktop on the left"
  )

  package static let desktopRight = String(
    localized: "Desktop on the Right",
    comment: "Keys row: the key that moves the Mac to its desktop on the right"
  )

  package static let lookUp = String(
    localized: "Look Up",
    comment: "Keys row: the key that looks up the word under the Mac's pointer; macOS's own name"
  )

  package static let customize = String(
    localized: "Customize Keys",
    comment: "Keys row: opens the page where the person arranges the row's keys"
  )

  package static let commands = String(
    localized: "Commands",
    comment: "Keys row: the title of the panel of the Mac's commands that opens over the trackpad while ⌘ is held"
  )

  package static let closeCommands = String(
    localized: "Close",
    comment: "Keys row: closes the panel of the Mac's commands without choosing one"
  )

  package static let showCommands = String(
    localized: "Show Commands",
    comment: "Keys row, VoiceOver: ⌘'s action that opens the panel of the Mac's commands, as holding ⌘ does"
  )

  package static let talk = String(
    localized: "Talk",
    comment: "Command palette, and VoiceOver on the keys row's microphone key: types what the person says"
  )

  package static let escape = String(localized: "Escape", comment: "Keys row, VoiceOver: the Escape key")

  package static let tab = String(localized: "Tab", comment: "Keys row, VoiceOver: the Tab key")

  package static let control = String(localized: "Control", comment: "Keys row, VoiceOver: the Control key")

  package static let option = String(localized: "Option", comment: "Keys row, VoiceOver: the Option key")

  package static let command = String(localized: "Command", comment: "Keys row, VoiceOver: the Command key")

  package static let shift = String(localized: "Shift", comment: "Keys row, VoiceOver: the Shift key")

  package static let left = String(localized: "Left Arrow", comment: "Keys row, VoiceOver: the left arrow key")

  package static let right = String(localized: "Right Arrow", comment: "Keys row, VoiceOver: the right arrow key")

  package static let up = String(localized: "Up Arrow", comment: "Keys row, VoiceOver: the up arrow key")

  package static let down = String(localized: "Down Arrow", comment: "Keys row, VoiceOver: the down arrow key")

  package static let arrows = String(
    localized: "Arrows",
    comment: "Keys row, VoiceOver: one key for the four arrows, pressed by sliding; its actions are the arrows"
  )

  package static let showKeyboard = String(
    localized: "Show Keyboard",
    comment: "Keys row, VoiceOver: the key that brings up the soft keyboard"
  )

  package static let hideKeyboard = String(
    localized: "Hide Keyboard",
    comment: "Keys row, VoiceOver: the key that puts the soft keyboard away while it shows"
  )

  package static let more = String(
    localized: "More Keys",
    comment: "Keys row, VoiceOver: swaps the middle's keys for the favorites, the shortcut keys, or back"
  )

  package static let allKeys = String(
    localized: "All Keys",
    comment: "Keys row: the key after the favorites that opens the list of every key and command, and the list's title"
  )

  package static let favorites = String(
    localized: "Favorites",
    comment: "Keys row, All Keys: the person's favorites, the keys More swaps into the row"
  )

  package static let commandKeys = String(
    localized: "Commands",
    comment: "Keys row, All Keys: the Mac's commands, Undo, Copy, Find and the like"
  )

  package static let macKeys = String(
    localized: "Mac",
    comment: "Keys row, All Keys: the Mac's own keys, Spotlight, Mission Control and the like"
  )

  package static let movingKeys = String(
    localized: "Moving",
    comment: "Keys row, All Keys: Forward Delete, Home, End, Page Up and Page Down"
  )

  package static let functionKeys = String(localized: "Function Keys", comment: "Keys row, All Keys: F1 to F12")

  package static let addFavorite = String(
    localized: "Add to Favorites",
    comment: "Keys row, All Keys: a key's menu, adds it to the keys More swaps into the row"
  )

  package static let removeFavorite = String(
    localized: "Remove from Favorites",
    comment: "Keys row, All Keys: a key's menu, takes it off the keys More swaps into the row"
  )

  package static let addKeys = String(
    localized: "Add",
    comment: "Keys row, All Keys: after the favorites, opens Customize Keys, where the person chooses them"
  )

  package static let addKeysHint = String(
    localized: "Opens Customize Keys",
    comment: "Keys row, All Keys, VoiceOver: what Add after the favorites does"
  )

  package static let closeAllKeys = String(
    localized: "Close",
    comment: "Keys row, All Keys: closes the list of every key"
  )

  package static let paste = String(
    localized: "Paste",
    comment: "Keys row, VoiceOver: pastes what was copied on this device on the Mac"
  )

  package static let forwardDelete = String(localized: "Forward Delete", comment: "Keys row, VoiceOver: the ⌦ key")

  package static let home = String(localized: "Home", comment: "Keys row, VoiceOver: the Home key")

  package static let end = String(localized: "End", comment: "Keys row, VoiceOver: the End key")

  package static let pageUp = String(localized: "Page Up", comment: "Keys row, VoiceOver: the Page Up key")

  package static let pageDown = String(localized: "Page Down", comment: "Keys row, VoiceOver: the Page Down key")

  package static let switchApps = String(
    localized: "Switch Apps",
    comment: "Keys row, VoiceOver: sends ⌘Tab to the Mac and holds ⌘ while the Mac's switcher shows"
  )

  package static let lastWindow = String(
    localized: "Last Window",
    comment: """
      Keys row and command palette: brings the Mac's window right behind the front one to the front; pressed again, it \
      goes back
      """
  )

  package static let spotlight = String(
    localized: "Spotlight",
    comment: "Keys row, VoiceOver: opens the Mac's Spotlight, as ⌘Space there"
  )

  package static let off = String(localized: "Off", comment: "Keys row, VoiceOver: a modifier that is up")

  package static let once = String(
    localized: "On for the next key",
    comment: "Keys row, VoiceOver: a modifier held for the next key, click or scroll, then let go"
  )

  package static let locked = String(
    localized: "Locked",
    comment: "Keys row, VoiceOver: a modifier held until it is tapped again"
  )

  package static let held = String(localized: "Held", comment: "Keys row, VoiceOver: a modifier a finger holds down")

  package static func function(_ number: Int) -> String {
    String(localized: "F\(number)", comment: "Keys row: a function key, F1 to F19, on its face and to VoiceOver")
  }

  package static let missionControl = String(
    localized: "Mission Control",
    comment: "Keys row: More's key that opens or closes the Mac's Mission Control; macOS's own name"
  )

  package static let appWindows = String(
    localized: "App Windows",
    comment: "Keys row: More's key that shows the windows of the app in front on the Mac, as App Exposé"
  )

  package static let showDesktop = String(
    localized: "Show Desktop",
    comment: "Keys row: More's key that shows the Mac's desktop; macOS's own name"
  )

  package static let apps = String(
    localized: "Apps",
    comment: "Keys row: More's key that opens the Mac's Apps, which shows every app; macOS's own name"
  )

  package static let notificationCenter = String(
    localized: "Notification Center",
    comment: "Keys row: More's key that opens or closes the Mac's Notification Center; macOS's own name"
  )

  /// What VoiceOver reads of a key after a pause: what the mode does, and the gesture that does a system action.
  ///
  /// - Returns: The hint; nil for a key that needs none.
  package static func hint(_ key: KeyRowKey) -> String? {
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
        localized: "Hold to show the other device’s commands",
        comment: "Keys row, VoiceOver: the hint of Command, which shows the Mac's commands while held"
      )
    case .lastWindow:
      String(
        localized: "Brings the window behind the front one forward, or goes back",
        comment: "Keys row, VoiceOver: the hint of Last Window"
      )
    case .switchApps:
      String(
        localized: "Hold, then slide on the trackpad to pick an app, and let go to switch",
        comment: "Keys row, VoiceOver: the hint of Switch Apps, held while a slide steps the Mac's app switcher"
      )
    case .paste:
      String(
        localized: "Pastes what you copied on this device, never what was copied on the other one",
        comment: "Keys row, VoiceOver: the hint of Paste, which sends this device's copy and pastes it on the Mac"
      )
    case .arrows:
      String(
        localized: "Swipe up or down to pick an arrow, then double-tap to press it",
        comment: "Keys row, VoiceOver: the hint of Arrows, whose four arrows are its actions"
      )
    default:
      nil
    }
  }

  /// One of the Mac's commands under its key: its name in the Mac's menus, shorter where that is too long for a tile.
  ///
  /// - Parameter command: The command.
  /// - Returns: Its name.
  package static func macCommand(_ command: MacCommand) -> String {
    switch command {
    case .closeWindow:
      String(localized: "Close Window", comment: "Keys row: the Mac’s command, ⌘W, under its symbol on a narrow tile")
    case .screenshotToolbar:
      String(
        localized: "Capture Tools",
        comment: "Keys row: the Mac's command that opens its toolbar for screenshots, ⇧⌘5, on a narrow tile"
      )
    default: MacMenuWords.command(command)
    }
  }

  package static let shown = String(
    localized: "Shown",
    comment: "Keys row, VoiceOver: the value of More Keys while the favorites show, and of Windows with its card"
  )

  package static let hidden = String(
    localized: "Hidden",
    comment: "Keys row, VoiceOver: the value of More Keys while the favorites don't show, and of Windows"
  )
}
