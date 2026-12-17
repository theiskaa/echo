/// A read of what was copied here for the viewer, asked for as it let go or as a copy was made while it held this Mac.
struct CopyRead: Equatable, Sendable {
  /// ``InputGate/stops`` as it was asked.
  let stops: Int
  /// For a copy made while the viewer held this Mac, ``InputGate/turns`` as it was looked at: it goes only while the
  /// viewer holds this Mac as then, never once it let go. Nil for a let go.
  var turns: Int?
  /// How many times posting had seen the screen lock as the copy was looked at, read only while it stays unlocked
  /// since, as the gate hears of a lock after posting does.
  var locks = 0
}
