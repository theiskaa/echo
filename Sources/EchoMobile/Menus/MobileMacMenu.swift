import EchoUI

/// The visited Mac's menu in the menu bar: its own items, sending ⌘Tab, ⌘Space and ⌘Q there, which iPadOS keeps, its
/// displays, when it has several, and the way out of the visit.
nonisolated struct MobileMacMenu: Equatable {
  /// Its name and icon and the items that send keys there, as the bar's View menu shows them too where there is no
  /// menu bar.
  var items: MacItemsState
  /// Its displays, when it has more than one; the shown one is checked.
  var displays: [DisplayChoice]
  /// The id of the one of `displays` shown; nil without a choice.
  var shownDisplay: UInt32?
  /// "Always Open on This Display", under them.
  var alwaysOpenItem: String
  /// Whether the Mac always opens on the display shown.
  var opensOnShown: Bool
  /// Whether Switch Apps and Spotlight take ⌥Tab and ⌥Space as their keys, as while those are remapped.
  var remapped: Bool
  /// "Disconnect", or "Cancel" before the Mac let this device in.
  var leave: String
}
