import EchoWire

/// What a view on the stage follows of its input: control starting or stopping, who takes the keys and how, each let
/// go, at which it stops what it has under way, as a gesture or a coast, the typed text changing by itself, what
/// goes to the Mac, and what the pad shows of its button.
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
  /// Something went to the Mac, with the modifiers down on it then; never a pointer's move.
  var sent: (InputMessage, Modifiers) -> Void = { _, _ in }
  /// What the pad shows of its button changed: free, carried, its grace or the lock (``PadDrag/Shown``).
  var padHeld: () -> Void = {}
}
