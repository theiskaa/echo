import EchoUI

/// Every key the person can place on the keys row, in its groups, each with the name it is kept by, and the row as it
/// stands until the person changes it: esc and ⌘ in the left card; ⇧, ⌥, ⌃, tab, Paste and Pointing in the middle; the
/// F-keys, the keys that move through a document and the Mac's keys in More's tray. More, the arrows and the on-screen
/// keyboard's key stand in the right card and are no catalog keys: More always stands, its tray ending in Customize,
/// and the arrows can only be hidden, as in the middle they would scroll out of reach. Pointing can't be removed: it is
/// the only way by touch to switch how fingers point. Pure.
nonisolated enum KeyRowCatalog {
  /// A group of keys, as Add Keys lists them.
  enum Group: CaseIterable {
    /// Esc, Tab, Space, Return, Delete and Paste.
    case keys
    /// ⌃, ⌥, ⌘ and ⇧.
    case modifiers
    /// ⌦, Home, End, Page Up and Page Down.
    case moving
    /// F1 to F19.
    case functionKeys
    /// The Mac's own: Switch Apps, Spotlight and the trackpad's gestures as keys.
    case mac
    /// Pointing.
    case touch
    /// The person's own shortcuts.
    case shortcuts
  }

  /// The keys of each group but the person's shortcuts, in their order.
  static let groups: [(group: Group, keys: [KeyRowKey])] = [
    (.keys, [.escape, .tab, .space, .returnKey, .delete, .paste]),
    (.modifiers, [.control, .option, .command, .shift]),
    (.moving, [.forwardDelete, .home, .end, .pageUp, .pageDown]),
    (.functionKeys, functionKeys),
    (
      .mac,
      [
        .switchApps, .spotlight, .missionControl, .appWindows, .showDesktop, .apps, .notificationCenter,
        .desktopLeft, .desktopRight, .lookUp,
      ]
    ),
    (.touch, [.mode]),
  ]

  /// The row until the person changes it.
  static let standard = KeyRowArrangement(
    left: [.escape, .command],
    middle: [.shift, .option, .control, .tab, .paste, .mode],
    more: Array(functionKeys.prefix(standardFunctionKeys)) + [
      .forwardDelete, .home, .end, .pageUp, .pageDown, .switchApps, .spotlight, .missionControl, .appWindows,
      .showDesktop, .apps, .notificationCenter,
    ],
    arrows: true
  )

  /// F1 to F19, the F-keys a Mac posts.
  static let functionKeys = (1...19)
    .map(KeyRowKey.function)

  // How many F-keys the standard row's tray holds, as a Mac's keyboard has.
  private static let standardFunctionKeys = 12

  /// The most keys the left card holds.
  static let leftMost = 2

  // Each catalog key but the person's shortcuts by the name it is kept by.
  private static let names: [KeyRowKey: String] = {
    var names: [KeyRowKey: String] = [
      .escape: "escape", .tab: "tab", .space: "space", .returnKey: "return", .delete: "delete", .paste: "paste",
      .control: "control", .option: "option", .command: "command", .shift: "shift", .forwardDelete: "forwardDelete",
      .home: "home", .end: "end", .pageUp: "pageUp", .pageDown: "pageDown", .switchApps: "switchApps",
      .spotlight: "spotlight", .missionControl: "missionControl", .appWindows: "appWindows",
      .showDesktop: "showDesktop", .apps: "apps", .notificationCenter: "notificationCenter",
      .desktopLeft: "desktopLeft", .desktopRight: "desktopRight", .lookUp: "lookUp", .mode: "pointing",
      .left: "left", .right: "right", .up: "up", .down: "down",
    ]
    for number in 1...19 {
      names[.function(number)] = "f\(number)"
    }
    return names
  }()
  private static let keys = Dictionary(uniqueKeysWithValues: names.map { ($1, $0) })
  private static let shortcutPrefix = "shortcut."

  /// The name a key is kept by: "escape", "f5", "shortcut." and a shortcut's id. The arrows' own keys have names too,
  /// as a shortcut's key, though they are no catalog keys.
  ///
  /// - Returns: Its name; nil for a key that is kept by none, as More.
  static func name(_ key: KeyRowKey) -> String? {
    if case .shortcut(let id) = key {
      return shortcutPrefix + id
    }
    return names[key]
  }

  /// The key a name keeps.
  ///
  /// - Returns: The key; nil for a name this Echo doesn't know.
  static func key(named name: String) -> KeyRowKey? {
    if name.hasPrefix(shortcutPrefix) {
      let id = String(name.dropFirst(shortcutPrefix.count))
      return id.isEmpty ? nil : .shortcut(id)
    }
    return keys[name]
  }

  /// Whether a key can stand in the left card, the middle or More's tray: a catalog key, or one of the person's own.
  ///
  /// - Returns: Whether it can.
  static func isPlaceable(_ key: KeyRowKey) -> Bool {
    if case .shortcut = key {
      return true
    }
    return groups.contains { $0.keys.contains(key) }
  }

  /// Whether the person can take a key off the row: every key but Pointing.
  ///
  /// - Returns: Whether they can.
  static func isRemovable(_ key: KeyRowKey) -> Bool {
    key != .mode
  }
}
