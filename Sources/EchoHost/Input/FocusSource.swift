import CoreGraphics

/// Where the app in front and its focus are read: a seam, live through Accessibility and faked in tests.
@MainActor
struct FocusSource {
  /// Calls `changed` with the app in front, if any, at once and whenever another app comes to the front, until the
  /// function returned is called.
  var fronts: (_ changed: @escaping @MainActor (pid_t?) -> Void) -> () -> Void
  /// Calls `changed` whenever the app's focus or focused window changes, and with `everything` its selection and its
  /// window moving or resizing too, until the function returned is called; nil when the app refuses to be observed.
  var observe: (_ app: pid_t, _ everything: Bool, _ changed: @escaping @MainActor () -> Void) -> (() -> Void)?
  /// The focus as it stands: in whichever app holds the keyboard's focus, a panel that never comes to the front among
  /// them, else in `app`, the app in front.
  var read: (_ app: pid_t?) -> FocusRead
}
