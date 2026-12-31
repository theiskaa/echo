/// What a finger slid at either side of the picture does in full screen, as the stage takes it, both sides together.
nonisolated enum FullScreenSwipe: Equatable, Sendable {
  /// It brings the sides in from the glass's edges, while they are out of sight.
  case brings
  /// It pushes them back out, while they stand there.
  case sendsAway
}
