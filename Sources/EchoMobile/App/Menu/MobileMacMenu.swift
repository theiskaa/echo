/// The visited Mac's menu in the menu bar: its displays, when it has several, sending ⌘Tab, ⌘Space and ⌘Q there,
/// which iPadOS keeps, and the way out of the visit.
nonisolated struct MobileMacMenu: Equatable {
  /// The Mac's name, the menu's title.
  var name: String
  /// Its displays by name, when it has more than one; the shown one is checked.
  var displays: [String]
  /// Which of `displays` shows, by place.
  var shownDisplay: Int
  /// "Switch Apps on Studio", which sends ⌘Tab, while controlling.
  var switchApps: String
  /// "Spotlight on Studio", which sends ⌘Space, while controlling.
  var spotlight: String
  /// "Quit App on Studio", which sends ⌘Q, while controlling; it has no key of its own.
  var quitApp: String
  /// Whether the two take ⌥Tab and ⌥Space as their keys, as while those are remapped.
  var remapped: Bool
  /// Whether the items that send keys apply: only while the person controls the Mac.
  var sends: Bool
  /// "Disconnect", or "Cancel" before the Mac let this device in.
  var leave: String
}
