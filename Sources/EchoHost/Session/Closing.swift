/// How this Mac ends the session running, as Stop, Forget, sharing off, another account in front or a newer session
/// ends it from here. The viewer is told goodbye each way.
enum Closing: Equatable, Sendable {
  /// The picture stops.
  case goodbye
  /// The same viewer is back on a new link: the picture is kept running for the session that replaces this one.
  case handOver
  /// Another account came in front: the picture stops, and the viewer is told why before the goodbye.
  case otherAccount
}
