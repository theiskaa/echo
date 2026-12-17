import EchoUI

/// What the View menu shows of Settings while it is key: the section shown, ticked among the sections, and whether
/// Previous Section and Next Section have one to turn to.
struct SettingsMenuState: Equatable {
  /// The section shown.
  var section: SettingsSection
  /// Whether there is a section above the one shown.
  var hasPrevious: Bool
  /// Whether there is a section below the one shown.
  var hasNext: Bool
}
