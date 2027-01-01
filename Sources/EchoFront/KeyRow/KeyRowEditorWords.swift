import Foundation

/// Customize Keys' words and the form for a shortcut of the person's own.
package enum KeyRowEditorWords {
  package static let title = String(
    localized: "Customize Keys",
    comment: "Customize Keys: its title, and its row on Settings › Keyboard and in the menus"
  )
  package static let menuItem = String(
    localized: "Customize Keys…",
    comment: "Menu bar's View, or View in the bar: opens Customize Keys"
  )
  package static let yourKeys = String(
    localized: "Your keys",
    comment: "Customize Keys: over the keys on the row, in the parts they stand in"
  )
  package static let inFullScreen = String(
    localized: "In full screen",
    comment: "Customize Keys, for full screen: over the keys at its left and at its right"
  )
  package static let dragHint = String(
    localized: "Drag a key to move it, or out to remove it. Tap for more.",
    comment: "Customize Keys: under the keys on the row"
  )
  package static let commands = String(
    localized: "Hold ⌘ for Commands",
    comment: "Customize Keys: the Mac's commands the panel shows while the row's ⌘ is held"
  )
  package static let commandsFootnote = String(
    localized: "Hold ⌘ still to show these. Slide to one and lift, or let go and tap.",
    comment: "Customize Keys: under the Mac's commands, how their panel opens and how one is chosen"
  )
  package static let left = String(localized: "Left", comment: "Customize Keys: the left card’s keys")
  package static let middle = String(localized: "Middle", comment: "Customize Keys: the middle’s keys")
  package static let right = String(localized: "Right", comment: "Customize Keys: the right card’s keys, which stay")
  package static let more = String(
    localized: "Favorites",
    comment: "Customize Keys: the favorites, the keys More swaps into the middle of the row in place of the person's"
  )
  package static let alwaysThere = String(
    localized: "Always there",
    comment: "Customize Keys: under Left and under Right, whose keys stay in view"
  )
  package static let scrolls = String(
    localized: "Scrolls",
    comment: "Customize Keys: under Middle, whose keys scroll sideways when they don't fit"
  )
  package static let scrollsDown = String(
    localized: "Scrolls when full",
    comment: "Customize Keys, for full screen: under the side whose keys scroll up and down when they don’t fit"
  )
  package static let behindMore = String(
    localized: "Behind More",
    comment:
      "Customize Keys: under Favorites; More is the key, drawn as four squares, that swaps them in for the middle"
  )
  package static let arrows = String(
    localized: "Arrows",
    comment: "Customize Keys: the switch that shows the arrow keys"
  )
  package static let keys = String(
    localized: "Keys",
    comment: "Customize Keys, Add: esc, tab, space, return and the like"
  )
  package static let modifiers = String(localized: "Modifiers", comment: "Customize Keys, Add: ⌃ ⌥ ⌘ ⇧")
  package static let moving = String(
    localized: "Moving",
    comment: "Customize Keys, Add: ⌦, home, end, page up and page down"
  )
  package static let functionKeys = String(localized: "Function Keys", comment: "Customize Keys, Add: F1 to F19")
  package static let commandKeys = String(
    localized: "Commands",
    comment: "Customize Keys, Add: the Mac's commands, Undo, Copy, Find and the like"
  )
  package static let mac = String(
    localized: "Mac",
    comment: "Customize Keys, Add: the Mac's own keys, Switch Apps, Spotlight, Mission Control and the like"
  )
  package static let yourShortcuts = String(
    localized: "Your Shortcuts",
    comment: "Customize Keys, Add: the person's own shortcuts"
  )
  package static let newShortcut = String(
    localized: "New Shortcut…",
    comment: "Customize Keys: opens the form for a new shortcut of the person's own"
  )
  package static let editShortcut = String(
    localized: "Edit Shortcut…",
    comment: "Customize Keys: a shortcut's menu, opens its form"
  )
  package static let remove = String(localized: "Remove", comment: "Customize Keys: takes a key off the row")
  package static let moveUp = String(
    localized: "Move Up",
    comment: "Customize Keys, VoiceOver: moves a key up its part"
  )
  package static let moveDown = String(
    localized: "Move Down",
    comment: "Customize Keys, VoiceOver: moves a key down its part"
  )
  package static let add = String(localized: "Add", comment: "Customize Keys: over the keys on no part, to add")
  package static let reset = String(
    localized: "Reset to Default",
    comment: "Customize Keys: puts the row back as it came"
  )
  package static let resetQuestion = String(
    localized: "Reset the keys row?",
    comment: "Customize Keys: Reset's question"
  )
  package static let resetMessage = String(
    localized: "Your keys and their order go back to the default. Your shortcuts stay under Add.",
    comment: "Customize Keys: under Reset's question"
  )
  package static let resetSidesQuestion = String(
    localized: "Reset the keys in full screen?",
    comment: "Customize Keys, for full screen: Reset’s question"
  )
  package static let resetSidesMessage = String(
    localized: "Full screen goes back to the keys of your keys row.",
    comment: "Customize Keys, for full screen: under Reset’s question"
  )
  package static let resetConfirm = String(localized: "Reset", comment: "Customize Keys: Reset’s question, the button")
  package static let cancel = String(localized: "Cancel", comment: "Customize Keys: cancels a question")
  package static let newTitle = String(
    localized: "New Shortcut",
    comment: "The shortcut's form: its title, for a new one"
  )
  package static let editTitle = String(
    localized: "Edit Shortcut",
    comment: "The shortcut's form: its title, editing one"
  )
  package static let name = String(localized: "Name", comment: "The shortcut’s form: its name’s field")
  package static let nameFootnote = String(
    localized: "Leave empty to name it after its keys.",
    comment: "The shortcut's form: under its name, before the shortcut has its key"
  )
  package static let shortcutKeys = String(
    localized: "Keys",
    comment: "The shortcut's form: over its modifiers and its key"
  )
  package static let key = String(
    localized: "Key",
    comment: "The shortcut's form: the menu of its last key, and what the menu's own key shows before one is picked"
  )
  package static let on = String(
    localized: "On",
    comment: "The shortcut's form, VoiceOver: a modifier the shortcut holds"
  )
  package static let off = String(
    localized: "Off",
    comment: "The shortcut's form, VoiceOver: a modifier the shortcut doesn't hold"
  )
  package static let keysHint = String(
    localized: "Tap the keys that go together, then choose the last one.",
    comment: "The shortcut's form: under its keys, ⌃ ⌥ ⇧ ⌘ to tap on or off and a menu of the last key"
  )
  package static let noKey = String(
    localized: "None",
    comment: "The shortcut's form: its key's menu, before one is picked"
  )
  package static let save = String(localized: "Save", comment: "The shortcut’s form: keeps it")
  package static let delete = String(
    localized: "Delete Shortcut",
    comment: "The shortcut's form: deletes the one edited"
  )
  package static let deleteQuestion = String(
    localized: "Delete this shortcut?",
    comment: "The shortcut's form: Delete's question, while the shortcut is among the person's keys"
  )
  package static let deleteMessage = String(
    localized: "It also leaves your keys.",
    comment: "The shortcut's form: under Delete's question"
  )
  package static let deleteConfirm = String(
    localized: "Delete",
    comment: "The shortcut's form: Delete's question, the button"
  )
  package static let theMac = String(
    localized: "the other device",
    comment: "The shortcut's form: the Mac a warning names, with no visit open"
  )

  /// "Move to Left", "Move to Middle", "Move to Favorites".
  package static func moveTo(_ part: String) -> String {
    String(
      localized: "Move to \(part)",
      comment: "Customize Keys: a key's menu, moves it to the end of that part; the part's name"
    )
  }

  /// "Add to Left", "Add to Middle", "Add to Favorites".
  package static func addTo(_ part: String) -> String {
    String(
      localized: "Add to \(part)",
      comment: "Customize Keys, Add: a key's menu, adds it to the end of that part; the part's name"
    )
  }

  /// What VoiceOver reads for a key that stays, and its part: "More Keys, Right".
  package static func spoken(_ name: String, in part: String) -> String {
    String(localized: "\(name), \(part)", comment: "Customize Keys, VoiceOver: a key’s name, then its part")
  }

  /// What VoiceOver reads for a key the person can move: "Shift, Middle, 3 of 9".
  package static func spoken(_ name: String, in part: String, at place: Int, of count: Int) -> String {
    String(
      localized: "\(name), \(part), \(place) of \(count)",
      comment: "Customize Keys, VoiceOver: a key's name, its part, then its place among the part's keys"
    )
  }

  /// Under the name, once the shortcut has its key: "Left empty, it is called ⇧⌘F4."
  package static func calledWithNoName(_ keys: String) -> String {
    String(
      localized: "Left empty, it is called \(keys).",
      comment: "The shortcut's form: under its name, with the shortcut's keys as macOS writes them"
    )
  }

  /// ⌥⇧⌘ with Delete.
  package static func emptiesTrash(_ mac: String) -> String {
    String(
      localized: "In Finder, empties the Trash on \(mac) without asking.",
      comment: "The shortcut's form: under ⌥⇧⌘⌫; the Mac's name"
    )
  }

  /// ⌘F5.
  package static func voiceOver(_ mac: String) -> String {
    String(localized: "Turns VoiceOver on or off on \(mac).", comment: "The shortcut’s form: under ⌘F5; the Mac’s name")
  }

  /// ⌃⌘Q, which can't be saved.
  package static func locks(_ mac: String) -> String {
    String(
      localized: "Locks \(mac)’s screen, which cuts you off until it’s unlocked, so it can’t be a shortcut.",
      comment: "The shortcut's form: under ⌃⌘Q, which Save refuses; the Mac's name"
    )
  }

  /// ⇧⌘Q or ⌥⇧⌘Q, which can't be saved.
  package static func logsOut(_ mac: String) -> String {
    String(
      localized: "Logs out of \(mac), which ends Echo there, so it can’t be a shortcut.",
      comment: "The shortcut's form: under ⇧⌘Q or ⌥⇧⌘Q, which Save refuses; the Mac's name"
    )
  }
}
