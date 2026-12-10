import EchoFront

/// The keyboard's part of Settings as it stands: the control shortcut, whether it is being recorded and what the last
/// key typed meanwhile did, and whether ⌥Tab and ⌥Space go as ⌘Tab and ⌘Space.
nonisolated struct MobileKeysChoice: Equatable {
  /// The control shortcut.
  var shortcut = ControlShortcut.mobileStandard
  /// Whether another is being recorded.
  var recording = false
  /// What the last key typed while recording did.
  var typed: ShortcutTyped?
  /// Whether ⌥Tab and ⌥Space go as ⌘Tab and ⌘Space.
  var remaps = true
}
