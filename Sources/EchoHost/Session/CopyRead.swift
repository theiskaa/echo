/// A read of what was copied here for the viewer, asked for as it let go or as a copy was made while it held this Mac.
struct CopyRead: Equatable, Sendable {
  /// ``InputGate/stops`` as it was asked.
  let stops: Int
  /// For a copy made while the viewer held this Mac, ``InputGate/turns`` as it was looked at: it goes only while the
  /// viewer holds this Mac as then, never once it let go. Nil for a let go.
  var turns: Int?
  /// How many let goes the viewer had sent in the session as it was asked, which the answer that nothing was copied
  /// says, so the viewer takes it only for its newest let go.
  var letGoes: UInt32 = 0
  /// How many times posting had seen the screen lock as the read was asked, read only while it stays unlocked since,
  /// as the gate hears of a lock after posting does.
  var locks = 0
  /// Whether posting saw the screen locked as the read was asked: then nothing is read, whatever came since.
  var locked = false
}
