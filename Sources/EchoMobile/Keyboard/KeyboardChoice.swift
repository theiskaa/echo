import EchoFront

/// The person's choices for the keys that go to the Mac, as Settings keeps them: the control shortcut, whether ⌥Tab
/// and ⌥Space go as ⌘Tab and ⌘Space, how a held key repeats, whether ⌘. goes as Esc, the person's own shortcuts
/// for the keys row, and the key that makes a trackpad's swipe the Mac's.
nonisolated struct KeyboardChoice: Equatable, Sendable {
  /// The control shortcut.
  var shortcut = ControlShortcut.standard
  /// Whether ⌥Tab and ⌥Space go as ⌘Tab and ⌘Space.
  var remaps = true
  /// How a held key repeats.
  var pace = KeyRepeatPace.standard
  /// Whether ⌘., which iPadOS gives as a bare Escape, goes to the Mac as Esc rather than as ⌘.
  var periodEscapes = true
  /// The person's own shortcuts for the keys row.
  var shortcuts: [RowShortcut] = []
  /// The key that, held, makes a trackpad's two-finger swipe the Mac trackpad's three-finger one.
  var swipeKey = SwipeKey.control
}
