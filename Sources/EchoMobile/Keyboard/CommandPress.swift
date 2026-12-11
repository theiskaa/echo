/// ⌘'s last press on a view taking the keys, which the line about ⌘Tab is told by (``SwitchHint``): when it went down,
/// when it came up or was cancelled, and whether another key went down while it was held, all on the presses' clock.
nonisolated struct CommandPress: Equatable {
  /// When ⌘ went down.
  let down: Duration
  /// When it came up or was cancelled; nil while it is held.
  var up: Duration?
  /// Whether another key went down while it was held.
  var otherKey = false
}
