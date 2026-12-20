/// Where a held key comes from, as each repeats its own keys by its own rule (``KeyRepeat/repeats(_:from:)``).
package enum KeyRepeatSource: Sendable {
  /// A Mac's own keyboard, through the picture or the event tap.
  case macKeyboard
  /// A hardware keyboard on this device.
  case deviceKeyboard
  /// The keys row, under a finger.
  case keyRow
}
