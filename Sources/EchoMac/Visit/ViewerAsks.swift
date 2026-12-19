/// What a visit on the main window's card asks of the app around it.
struct ViewerAsks {
  /// Brings the main window forward, where the visit shows.
  var present: () -> Void
  /// Checks for the newer Echo in the main window, or opens the page it is downloaded from.
  var download: () -> Void
  /// A visit moved on, so the paired Macs are read again.
  var changed: () -> Void
}
