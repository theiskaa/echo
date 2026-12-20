/// Why a paste sent nothing: the copy on this device couldn't go as it is, so the Mac's own clipboard is never pasted
/// in its place.
public enum PasteMiss: Error, Equatable, Sendable {
  /// Nothing is copied here, or its text is empty.
  case nothing
  /// What is copied here is of a kind that doesn't go: anything but text, files or a picture.
  case notText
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
  /// The app the files or picture were copied in didn't hand them all over in time, as one still being downloaded:
  /// none of them went, and the next paste tries again.
  case notReady
  /// Echo couldn't make its own copy of what was copied, as its folder couldn't be made or the app's copy of an item
  /// failed: none of them went, and the next paste tries again.
  case notCopied
}
