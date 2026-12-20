/// What became of files or a picture from the other Mac as they were put on this device's clipboard, decided at the
/// moment of writing.
public enum ClipboardPlacing: Equatable, Sendable {
  /// They are on the clipboard.
  case placed
  /// Something was copied here since the let go they answer, which is kept.
  case newerHere
  /// The clipboard can't be written now, as with Echo in the background or the device locked; nothing was written.
  case unavailable
  /// They are no longer wanted there: the person cancelled, a newer copy from the other Mac took their place, or
  /// another visit has the clipboard now.
  case withdrawn
}
