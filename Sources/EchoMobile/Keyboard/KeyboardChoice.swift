import EchoFront

/// The person's choices for the keys that go to the Mac, as Settings keeps them: the control shortcut, whether ⌥Tab
/// and ⌥Space go as ⌘Tab and ⌘Space, how a held key repeats, and whether ⌘. goes as Esc.
nonisolated struct KeyboardChoice: Equatable, Sendable {
  /// The control shortcut.
  var shortcut = ControlShortcut.mobileStandard
  /// Whether ⌥Tab and ⌥Space go as ⌘Tab and ⌘Space.
  var remaps = true
  /// How a held key repeats.
  var pace = KeyRepeatPace.standard
  /// Whether ⌘., which iPadOS gives as a bare Escape, goes to the Mac as Esc rather than as ⌘.
  var periodEscapes = true
}
