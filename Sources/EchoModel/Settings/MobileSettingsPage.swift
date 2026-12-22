/// A page of Settings on iOS, as the sheet holds them over its first page: a section's, a paired Mac's, the list of
/// gestures, the control shortcut's, Customize Keys, or the form for a shortcut.
public enum MobileSettingsPage: Hashable, Sendable {
  /// A section's page, from its row on the first page.
  case section(SettingsSection)
  /// A paired Mac's page, from its row on Macs' page, by the row's id.
  case mac(String)
  /// The gestures on the Mac's picture, from Touch's page.
  case gestures
  /// The control shortcut's card, from Keyboard's page, where another is recorded.
  case controlShortcut
  /// Customize Keys, from Keyboard's page, More's tray or the menus.
  case customizeKeys
  /// The form for a shortcut of the person's own, from Customize Keys.
  case shortcut
}
