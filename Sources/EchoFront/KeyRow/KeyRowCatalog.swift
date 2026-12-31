import EchoModel

/// Every key the person can place on the keys row, in its groups, each with the name it is kept by, and the row as it
/// stands until the person changes it. Pure.
package enum KeyRowCatalog {
  /// A group of keys, as Add lists them.
  package enum Group: CaseIterable {
    /// Esc, Tab, Space, Return, Delete, Paste and Actions, which opens the command palette.
    case keys
    /// ⌃, ⌥, ⌘ and ⇧.
    case modifiers
    /// ⌦, Home, End, Page Up and Page Down.
    case moving
    /// F1 to F19.
    case functionKeys
    /// The Mac's own: Switch Apps, its windows, Spotlight and the trackpad's gestures as keys.
    case mac
    /// The Mac's commands, as Undo and Copy, each sent with its own keys alone.
    case commands
    /// The person's own shortcuts.
    case shortcuts
  }

  /// The keys of each group but the person's shortcuts, in their order.
  package static let groups: [(group: Group, keys: [KeyRowKey])] = [
    (.keys, [.escape, .tab, .space, .returnKey, .delete, .paste, .palette]),
    (.modifiers, [.control, .option, .command, .shift]),
    (.moving, [.forwardDelete, .home, .end, .pageUp, .pageDown]),
    (.functionKeys, functionKeys),
    (.commands, commands),
    (
      .mac,
      [
        .switchApps, .windows, .lastWindow, .spotlight, .missionControl, .appWindows, .showDesktop, .apps,
        .notificationCenter, .desktopLeft, .desktopRight, .lookUp,
      ]
    ),
  ]

  /// The row until the person changes it: on the left Actions alone, with room for the keys the person pins, then esc
  /// and tab, the modifiers with ⌘, the one used most, before ⇧, so an upright phone shows all four and the narrowest
  /// leaves out ⇧, and Paste, the same upright and sideways; and the favorites More swaps in, the commands people reach
  /// for most.
  package static let standard = KeyRowArrangement(
    left: [.palette],
    middle: [.escape, .tab, .control, .option, .command, .shift, .paste],
    more: [
      .macCommand(.undo), .macCommand(.copy), .macCommand(.selectAll), .macCommand(.find), .macCommand(.switchApp),
      .spotlight, .macCommand(.screenshot),
    ],
    arrows: true
  )

  /// F1 to F19, the F-keys a Mac posts.
  package static let functionKeys = (1...19)
    .map(KeyRowKey.function)

  /// The Mac's commands as keys, in the panel's order.
  package static let commands = KeyRowCommands.catalog
    .map(KeyRowKey.macCommand)

  /// The most keys the left card holds beside Actions.
  package static let leftMost = 2

  // Each catalog key but the person's shortcuts by the name it is kept by.
  private static let names: [KeyRowKey: String] = {
    var names: [KeyRowKey: String] = [
      .escape: "escape", .tab: "tab", .space: "space", .returnKey: "return", .delete: "delete", .paste: "paste",
      .control: "control", .option: "option", .command: "command", .shift: "shift", .forwardDelete: "forwardDelete",
      .home: "home", .end: "end", .pageUp: "pageUp", .pageDown: "pageDown", .switchApps: "switchApps",
      .windows: "windows", .lastWindow: "lastWindow",
      .spotlight: "spotlight", .missionControl: "missionControl", .appWindows: "appWindows",
      .showDesktop: "showDesktop", .apps: "apps", .notificationCenter: "notificationCenter",
      .desktopLeft: "desktopLeft", .desktopRight: "desktopRight", .lookUp: "lookUp",
      .left: "left", .right: "right", .up: "up", .down: "down", .palette: "palette",
    ]
    for number in 1...19 {
      names[.function(number)] = "f\(number)"
    }
    return names
  }()
  private static let keys = Dictionary(uniqueKeysWithValues: names.map { ($1, $0) })
  private static let shortcutPrefix = "shortcut."
  private static let commandPrefix = "command."
  private static let characterPrefix = "character."

  /// The name a key is kept by: "escape", "f5", "command.undo", "character./", "shortcut." and a shortcut's id. The
  /// arrows' own keys and the characters have names too, as a shortcut's key, though they are no catalog keys.
  ///
  /// - Returns: Its name; nil for a key that is kept by none, as More.
  package static func name(_ key: KeyRowKey) -> String? {
    if case .shortcut(let id) = key {
      return shortcutPrefix + id
    }
    if case .macCommand(let command) = key {
      return commandPrefix + command.rawValue
    }
    if case .character(let character) = key {
      return characterPrefix + String(character)
    }
    return names[key]
  }

  /// The key a name keeps.
  ///
  /// - Returns: The key; nil for a name this Echo doesn't know.
  package static func key(named name: String) -> KeyRowKey? {
    if name.hasPrefix(shortcutPrefix) {
      let id = String(name.dropFirst(shortcutPrefix.count))
      return id.isEmpty ? nil : .shortcut(id)
    }
    if name.hasPrefix(commandPrefix) {
      return MacCommand(rawValue: String(name.dropFirst(commandPrefix.count)))
        .map(KeyRowKey.macCommand)
    }
    if name.hasPrefix(characterPrefix) {
      let character = name.dropFirst(characterPrefix.count)
      return character.count == 1 ? character.first.map(KeyRowKey.character) : nil
    }
    return keys[name]
  }

  /// Whether a key can stand in the left card, the middle or the favorites: a catalog key, or one of the person's own.
  ///
  /// - Returns: Whether it can.
  package static func isPlaceable(_ key: KeyRowKey) -> Bool {
    if case .shortcut = key {
      return true
    }
    return groups.contains { $0.keys.contains(key) }
  }
}
