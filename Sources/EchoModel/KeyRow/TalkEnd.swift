/// What comes of the words the person said (``TalkState``), each a key in the keys row's place, in the order they stand
/// toward its end.
public enum TalkEnd: CaseIterable, Hashable, Sendable {
  /// Throws them away.
  case discard
  /// Types them on the Mac, then presses Return.
  case typeAndReturn
  /// Types them on the Mac.
  case type
}
