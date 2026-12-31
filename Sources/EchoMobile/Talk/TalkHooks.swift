import EchoUI

/// What a talk asks of the stage it is on, beyond its input.
struct TalkHooks {
  /// The microphone is about to open: the Mac's sound goes quiet, so it isn't heard as words.
  var opens: () -> Void = {}
  /// The microphone let go, or is about to as nobody waits for it; whether the Mac's sound may come back.
  var closed: (_ soundReturns: Bool) -> Void = { _ in }
  /// Says why the person can't talk now, or that they can.
  var tell: (KeyRowTip) -> Void = { _ in }
  /// Has VoiceOver, where it runs, say something at once.
  var announce: (String) -> Void = { _ in }
}
