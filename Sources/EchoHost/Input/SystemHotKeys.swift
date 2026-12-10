/// Whether a system action's shortcut is on, judged against macOS's own list of shortcuts. The list says nothing of
/// which shortcut an entry is, so only a chord it holds exactly once can be told; one it holds more than once, as the
/// arrows' chords are held by the desktops and the window tiling shortcuts alike, can't be. Pure.
enum SystemHotKeys {
  /// Whether a shortcut may be posted: listed once and on, or listed more than once, which can't be told and is taken
  /// as on. Listed once and off, or not listed, it would only reach the app in front.
  ///
  /// - Parameters:
  ///   - shortcut: The shortcut.
  ///   - list: Every shortcut macOS lists, on or off, fn in their modifiers as the list gives it.
  /// - Returns: Whether it may.
  static func allows(_ shortcut: SystemShortcut, in list: [SymbolicHotKey]) -> Bool {
    let listings = list.filter { entry in
      entry.code == Int(shortcut.code) && SymbolicHotKey.modifiers(entry.modifiers) == shortcut.modifiers
    }
    return listings.count > 1 || listings.map(\.enabled) == [true]
  }
}
