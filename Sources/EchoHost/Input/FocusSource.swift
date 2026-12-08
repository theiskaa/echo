import CoreGraphics

/// Where the app in front and its focus are read: a seam, live through Accessibility and faked in tests.
@MainActor
struct FocusSource {
  /// The app in front, if any.
  var front: () -> pid_t?
  /// Calls `changed` whenever another app comes to the front, until the function returned is called.
  var fronts: (_ changed: @escaping @MainActor () -> Void) -> () -> Void
  /// Calls `changed` whenever the app's focus, selection or focused window changes, until the function returned is
  /// called; nil when the app refuses to be observed.
  var observe: (_ app: pid_t, _ changed: @escaping @MainActor () -> Void) -> (() -> Void)?
  /// The app's focused window and caret, in global points from the top left of the main display; nil when unknown.
  var rects: (_ app: pid_t) -> (window: CGRect?, caret: CGRect?)
}
