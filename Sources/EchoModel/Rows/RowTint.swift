/// The colour of an icon's tile: a setting's on iOS, where a row has one, and a permission's in the Mac's Settings.
public enum RowTint: Equatable, Sendable {
  /// Save Energy.
  case green
  /// Files, Start in Control, and Accessibility.
  case blue
  /// Screen Recording.
  case red
  /// Haptics on iOS.
  case pink
}
