/// The visited Mac's menu in the menu bar: its displays, when it has several, and the way out of the visit.
nonisolated struct MobileMacMenu: Equatable {
  /// The Mac's name, the menu's title.
  var name: String
  /// Its displays by name, when it has more than one; the shown one is checked.
  var displays: [String]
  /// Which of `displays` shows, by place.
  var shownDisplay: Int
  /// "Disconnect", or "Cancel" before the Mac let this device in.
  var leave: String
}
