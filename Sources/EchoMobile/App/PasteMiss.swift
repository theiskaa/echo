/// Why the keys row's Paste sent nothing: the copy on this device couldn't go as it is, so the Mac's own clipboard is
/// never pasted in its place.
nonisolated enum PasteMiss: Error, Equatable {
  /// Nothing copied here has text, or its text is empty.
  case nothing
  /// Its app marked the copy private, concealed or transient, so it is never read.
  case marked
  /// The copy holds several things, of which only the first would go.
  case several
  /// The read gave nothing back, as when the person didn't allow it.
  case unreadable
  /// Its text is longer than the most that goes.
  case tooLong
  /// Something new was copied while it was read, so what was read may not be what the person chose.
  case changed
}
