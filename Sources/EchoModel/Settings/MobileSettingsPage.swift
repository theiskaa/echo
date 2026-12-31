/// A page of Settings on iOS, as the sheet holds them over its first page: a section's, the list of gestures, the
/// control shortcut's, Customize Keys, or the form for a shortcut.
public enum MobileSettingsPage: Hashable, Sendable {
  /// A section's page, from its row on the first page.
  case section(SettingsSection)
  /// The gestures on the Mac's picture, from Touch's page.
  case gestures
  /// The control shortcut's card, from Keyboard's page, where another is recorded.
  case controlShortcut
  /// Customize Keys, for the row from Keyboard's page and for full screen's sides from Full Screen's, or from the list
  /// of every key and the menus.
  case customizeKeys(KeysPlace)
  /// The form for a shortcut of the person's own, from Customize Keys.
  case shortcut
}
