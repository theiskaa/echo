/// Where a visit's command comes from in the Mac app, which says what goes with it
/// (``MainController/handle(_:from:)``).
enum ViewerOrigin {
  /// The main window: its header, its messages and its pages. Disconnect while the picture has the screen leaves full
  /// screen after the visit.
  case window
  /// The main menu's own items: Take Control, Stats and the scale reach the visit at once, even while Echo closes, and
  /// the way out leaves the window as it is.
  case menu
}
