/// What a view on the stage follows of its input: control starting or stopping, the keys taken or not, the on-screen
/// keyboard asked for or not, each let go, at which it stops what it has under way, as a gesture or a coast, and the
/// typed text changing by itself.
struct StageFollower {
  /// Control started or stopped.
  var controlChanged: (Bool) -> Void = { _ in }
  /// A view on the stage started or stopped taking the keys.
  var keysChanged: (Bool) -> Void = { _ in }
  /// The person asked for the on-screen keyboard, or it went.
  var typingChanged: () -> Void = {}
  /// Everything held on the Mac was let go.
  var letGo: () -> Void = {}
  /// The text the on-screen keyboard reads changed by itself, as the tail was cut or emptied.
  var typedChanged: () -> Void = {}
}
