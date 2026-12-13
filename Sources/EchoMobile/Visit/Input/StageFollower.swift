/// What a view on the stage follows of its input: control starting or stopping, who takes the keys and how, each let
/// go, at which it stops what it has under way, as a gesture or a coast, the typed text changing by itself, and each
/// key or text typed to the Mac.
struct StageFollower {
  /// Control started or stopped.
  var controlChanged: (Bool) -> Void = { _ in }
  /// The stage started or stopped taking the keys, the on-screen keyboard was asked for or went, or the field it types
  /// into became a password field or stopped being one.
  var keysChanged: () -> Void = {}
  /// Everything held on the Mac was let go.
  var letGo: () -> Void = {}
  /// The pointer's buttons came up while control goes on: the gestures under way are cut short.
  var cut: () -> Void = {}
  /// The text the on-screen keyboard reads changed by itself, as the tail was cut or emptied.
  var typedChanged: () -> Void = {}
  /// A key other than a modifier went down on the Mac, or text went.
  var typed: () -> Void = {}
}
