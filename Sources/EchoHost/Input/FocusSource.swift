import CoreGraphics

/// Where the app in front and its focus are read: a seam, live through Accessibility and faked in tests.
@MainActor
struct FocusSource {
  /// Calls `changed` with the app in front, if any, at once and whenever another app comes to the front, until the
  /// function returned is called.
  var fronts: (_ changed: @escaping @MainActor (pid_t?) -> Void) -> () -> Void
  /// Calls `changed` whenever the app's focus, focused window or selection changes, or its window moves or resizes,
  /// until the function returned is called; nil when the app refuses to be observed.
  var observe: (_ app: pid_t, _ changed: @escaping @MainActor () -> Void) -> (() -> Void)?
  /// The focus as it stands: in whichever app holds the keyboard's focus, a panel that never comes to the front among
  /// them, else in `app`, the app in front.
  var read: (_ app: pid_t?) -> FocusRead
  /// Asks the app followed in front for its accessibility tree, where it is a Chromium app that builds none until
  /// asked, and lets the one followed before go back as it was; nil lets it go and asks none.
  var asks: @MainActor (_ app: pid_t?) -> Void
  /// Calls `then` once `wait` has passed.
  var after: (_ wait: Duration, _ then: @escaping @MainActor () -> Void) -> Void
}
