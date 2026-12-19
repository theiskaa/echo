/// What the dot before the viewer's state says, which EchoUI's colour tokens colour by its meaning.
public enum ViewerDot: Equatable, Sendable {
  /// Watching.
  case live
  /// Controlling.
  case acting
  /// Waiting or reconnecting.
  case waiting
  /// Anything else.
  case resting
}
