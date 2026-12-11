import CoreGraphics
import EchoWire

/// The focus as read once: the app it is in, the element and its frame, its window and caret, and whether it takes
/// typing.
struct FocusRead {
  /// The app whose focus was read; nil when none was.
  var app: pid_t?
  /// The focused element, compared as Accessibility compares elements; nil when none has focus or it wasn't read.
  var element: AnyHashable?
  /// The focused element's frame, in global points from the top left of the main display; nil when unknown.
  var frame: CGRect?
  /// The app's focused window, in the same points; nil when unknown.
  var window: CGRect?
  /// The caret, in the same points; nil when unknown.
  var caret: CGRect?
  /// Whether what has focus takes typing.
  var field = Focus.Field.unknown
  /// Whether the app didn't answer in time, so nothing more was asked of it.
  var timedOut = false
}
