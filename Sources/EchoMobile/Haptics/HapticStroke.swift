import EchoUI

/// What a moment that plays once is played once for: a stroke on the stage, from the first finger landing to the last
/// lifting, or one touch on a key of the keys row, from its landing to its lift or cancel.
nonisolated enum HapticStroke: Hashable {
  /// Fingers on the stage.
  case stage
  /// A finger on this key of the keys row.
  case key(KeyRowKey)
}
