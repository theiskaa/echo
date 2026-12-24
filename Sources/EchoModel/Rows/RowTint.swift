/// The colour of a setting's icon where the row is a place or a permission, as System Settings colours its own; a row
/// without one keeps the quiet grey.
public enum RowTint: Equatable, Sendable {
  /// Sharing this Mac, and Save Energy on iOS.
  case green
  /// Who may control it, Accessibility, and Files on iOS.
  case blue
  /// Recording the screen.
  case red
}
