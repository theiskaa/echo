import EchoUI

/// What the View menu shows of Settings while it is key: the section shown, ticked among the sections, and whether Back
/// and Forward have a page to go to.
struct SettingsMenuState: Equatable {
  /// The section shown.
  var section: SettingsSection
  /// Whether a page was seen before this one.
  var canGoBack: Bool
  /// Whether Back left a page to go forward to.
  var canGoForward: Bool
}
