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
  package static let scrolls = String(
    localized: "At this width, the middle scrolls.",
    comment: "Customize Keys: under the row's preview, where its middle's keys don't all fit"
  )
  package static let fits = String(
    localized: "At this width, every key fits.",
    comment: "Customize Keys: under the row's preview, where every key fits"
  )
  package static let commands = String(
    localized: "Hold ⌘ for Commands",
    comment: "Customize Keys: the Mac's commands the panel shows while the row's ⌘ is held"
  )
  package static let commandsFootnote = String(
    localized: "Hold ⌘ still to show these. Slide to one and lift, or let go and tap.",
    comment: "Customize Keys: under the Mac's commands, how their panel opens and how one is chosen"
  )
  package static let left = String(localized: "Left", comment: "Customize Keys: the left card's keys")
  package static let middle = String(localized: "Middle", comment: "Customize Keys: the middle's keys")
  package static let right = String(localized: "Right", comment: "Customize Keys: the right card's keys, which stay")
  package static let more = String(
    localized: "Favorites",
    comment: "Customize Keys: the favorites, the keys More swaps into the middle of the row in place of the person's"
  )
  package static let leftFootnote = String(
    localized: "Up to two keys, always at the left end. On a very narrow screen they scroll with the middle.",
    comment: "Customize Keys: under the left card's keys"
  )
  package static let middleFootnote = String(
    localized: "Scrolls sideways when the keys don't fit.",
    comment: "Customize Keys: under the middle's keys"
  )
  package static let rightFootnote = String(
    localized: "Always in view.",
    comment: "Customize Keys: under the right card's keys"
  )
  package static let moreFootnote = String(
    localized: "Tap More to swap these in for your keys.",
    comment: "Customize Keys: under the favorites; More is the key, drawn as four squares, that swaps them in"
  )
  package static let arrows = String(
    localized: "Arrows",
    comment: "Customize Keys: the switch that shows the arrow keys"
  )
  package static let addKeys = String(localized: "Add Keys", comment: "Customize Keys: the keys on no part, to add")
  package static let keys = String(
    localized: "Keys",
    comment: "Customize Keys, Add Keys: esc, tab, space, return and the like"
  )
  package static let modifiers = String(localized: "Modifiers", comment: "Customize Keys, Add Keys: ⌃ ⌥ ⌘ ⇧")
  package static let moving = String(
    localized: "Moving",
    comment: "Customize Keys, Add Keys: ⌦, home, end, page up and page down"
  )
  package static let functionKeys = String(localized: "Function Keys", comment: "Customize Keys, Add Keys: F1 to F19")
  package static let commandKeys = String(
    localized: "Commands",
    comment: "Customize Keys, Add Keys: the Mac's commands, Undo, Copy, Find and the like"
  )
  package static let mac = String(
    localized: "Mac",
    comment: "Customize Keys, Add Keys: the Mac's own keys, Switch Apps, Spotlight, Mission Control and the like"
  )
  package static let yourShortcuts = String(
    localized: "Your Shortcuts",
    comment: "Customize Keys, Add Keys: the person's own shortcuts"
  )
  package static let newShortcut = String(
    localized: "New Shortcut…",
    comment: "Customize Keys: opens the form for a new shortcut of the person's own"
  )
  package static let editShortcut = String(
    localized: "Edit Shortcut…",
    comment: "Customize Keys: a shortcut's menu, opens its form"
  )
  package static let move = String(
    localized: "Move",
    comment: "Customize Keys: a key's menu, which moves it to another part"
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
  package static let add = String(localized: "Add", comment: "Customize Keys, VoiceOver: a key's menu under Add Keys")
  package static let reset = String(
    localized: "Reset to Default",
    comment: "Customize Keys: puts the row back as it came"
  )
  package static let resetQuestion = String(
    localized: "Reset the keys row?",
    comment: "Customize Keys: Reset's question"
  )
  package static let resetMessage = String(
    localized: "Your keys and their order go back to the default. Your shortcuts stay under Add Keys.",
    comment: "Customize Keys: under Reset's question"
  )
  package static let resetConfirm = String(localized: "Reset", comment: "Customize Keys: Reset's question, the button")
  package static let cancel = String(
    localized: "Cancel",
    comment: "Customize Keys: cancels a question or the shortcut's form"
  )
  package static let newTitle = String(
    localized: "New Shortcut",
    comment: "The shortcut's form: its title, for a new one"
  )
  package static let editTitle = String(
    localized: "Edit Shortcut",
    comment: "The shortcut's form: its title, editing one"
  )
  package static let name = String(localized: "Name", comment: "The shortcut's form: its name's field")
  package static let nameFootnote = String(
    localized: "Leave empty to name it after its keys.",
    comment: "The shortcut's form: under its name"
  )
  package static let shortcutKeys = String(
    localized: "Keys",
    comment: "The shortcut's form: over its modifiers and its key"
  )
  package static let key = String(localized: "Key", comment: "The shortcut's form: the menu of its key")
  package static let noKey = String(
    localized: "None",
    comment: "The shortcut's form: its key's menu, before one is picked"
  )
  package static let save = String(localized: "Save", comment: "The shortcut's form: keeps it")
  package static let delete = String(
    localized: "Delete Shortcut",
    comment: "The shortcut's form: deletes the one edited"
  )
  package static let deleteQuestion = String(
    localized: "Delete this shortcut?",
    comment: "The shortcut's form: Delete's question, while the shortcut stands on the row"
  )
  package static let deleteMessage = String(
    localized: "It also leaves the keys row.",
    comment: "The shortcut's form: under Delete's question"
  )
  package static let deleteConfirm = String(
    localized: "Delete",
    comment: "The shortcut's form: Delete's question, the button"
  )
  package static let theMac = String(
    localized: "the Mac",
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
      comment: "Customize Keys, Add Keys: a key's menu, adds it to the end of that part; the part's name"
    )
  }

  /// What VoiceOver reads for a key and its part: "Shift, Middle".
  package static func spoken(_ name: String, in part: String) -> String {
    String(localized: "\(name), \(part)", comment: "Customize Keys, VoiceOver: a key's name, then its part")
  }

  /// A modifier's switch: "⌃ Control".
  package static func modifier(_ glyph: String, _ name: String) -> String {
    String(localized: "\(glyph) \(name)", comment: "The shortcut's form: a modifier's switch, its glyph and name")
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
    String(localized: "Turns VoiceOver on or off on \(mac).", comment: "The shortcut's form: under ⌘F5; the Mac's name")
  }

  /// ⌃⌘Q, which can't be saved.
  package static func locks(_ mac: String) -> String {
    String(
      localized: "Locks \(mac)'s screen, which Echo can't unlock, so it can't be a shortcut.",
      comment: "The shortcut's form: under ⌃⌘Q, which Save refuses; the Mac's name"
    )
  }

  /// ⇧⌘Q or ⌥⇧⌘Q, which can't be saved.
  package static func logsOut(_ mac: String) -> String {
    String(
      localized: "Logs out of \(mac), which ends Echo there, so it can't be a shortcut.",
      comment: "The shortcut's form: under ⇧⌘Q or ⌥⇧⌘Q, which Save refuses; the Mac's name"
    )
  }
}
