/// How long a viewer may come back to a Mac it lost, which both Macs keep to. The viewer gives a link up after
/// ``silence`` without a reply, and tries again for ``tries`` after a drop. The shared Mac keeps what it holds for the
/// viewer, and an update waits, ``within`` after a session ends: the tries and the silence before them, as that Mac may
/// see the session end that much sooner than the viewer starts trying.
public enum ComeBack {
  /// How long a viewer tries again after a drop: two minutes.
  public static let tries = Duration.seconds(120)
  /// How long a link goes without a reply before its viewer gives it up: five seconds.
  public static let silence = Duration.seconds(5)
  /// How long after a session ends its viewer may still come back on a new link.
  public static let within = tries + silence
}
