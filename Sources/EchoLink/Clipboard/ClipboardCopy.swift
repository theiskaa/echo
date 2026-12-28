import EchoWire
import Foundation

/// What was copied on this Mac since Echo last looked.
public enum ClipboardCopy: Equatable, Sendable {
  /// Text to send.
  case text(ClipboardText)
  /// Files and folders, on this Mac: the files a copy in Finder names.
  case files([URL])
  /// A picture: a screenshot copied to the clipboard, or an image copied from an app. As ``Clipboard`` reads it, the
  /// bytes as they were copied; as it goes, a PNG (``asPNG()``).
  case picture(Data)
  /// Something was copied, but macOS would ask the person before Echo reads it.
  case notAllowed
  /// Something new was copied that can't go as the person pastes it, and why: its app marked it private, it is too
  /// long, it couldn't be read, or it changed as it was read. Its ⌘V pastes nothing, so the other Mac's older copy
  /// never goes in its place.
  case unusable(PasteMiss)
}
