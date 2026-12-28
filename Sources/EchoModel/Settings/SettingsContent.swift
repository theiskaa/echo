/// The page of one of the Mac's sections.
public enum SettingsContent: Equatable, Sendable {
  /// This Mac, sharing it, and how a new device gets in.
  case thisMac(ThisMacPageState)
  /// The app's version, updates and opening at login.
  case general(GeneralPageState)
  /// The devices that open this Mac and the Macs it opens.
  case macs(MacsPageState)
  /// How the other Mac's picture shows.
  case picture(PicturePageState)
  /// The control shortcut and the keys that go across.
  case keyboard(KeyboardPageState)
  /// What Echo needs from macOS.
  case permissions(PermissionsPageState)
}
