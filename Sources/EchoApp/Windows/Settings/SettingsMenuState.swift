import EchoUI

/// What the View menu shows of Settings while it is key: the section shown, ticked among the sections, and whether
/// Back and Forward have somewhere to go.
struct SettingsMenuState: Equatable {
  /// The section shown.
  var section: SettingsSection
  /// Whether there is a section to go back to.
  var canGoBack: Bool
  /// Whether there is a section to go forward to.
  var canGoForward: Bool
}
