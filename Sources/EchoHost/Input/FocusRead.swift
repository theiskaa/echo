import CoreGraphics
import EchoWire

/// The focus as read once: the app it is in, the element, its window and caret, and whether it takes typing.
struct FocusRead {
  /// The app whose focus was read; nil when none was.
  var app: pid_t?
  /// The focused element, compared as Accessibility compares elements; nil when none has focus or it wasn't read.
  var element: AnyHashable?
  /// The app's focused window, in global points from the top left of the main display; nil when unknown.
  var window: CGRect?
  /// The caret, in the same points; nil when unknown.
  var caret: CGRect?
  /// Whether what has focus takes typing.
  var field = Focus.Field.unknown
}
