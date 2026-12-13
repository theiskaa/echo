/// The sheet that scans a Mac's code on iOS: its title, Cancel, what stands under the camera, the way to the page for
/// adding a Mac, and, after a read that opens a visit, the wait on the Mac just scanned.
public struct ScanSheetState: Equatable, Sendable {
  /// "Scan the Code".
  public var title: String
  /// "Cancel".
  public var cancel: String
  /// What stands under the camera.
  public var under: ScanUnder
  /// "Other ways to add a Mac", under that.
  public var otherWays: String
  /// The wait on the Mac just scanned, its camera stopped; nil while the person scans.
  public var wait: ScanWaitState?

  /// Creates the sheet.
  public init(title: String, cancel: String, under: ScanUnder, otherWays: String, wait: ScanWaitState? = nil) {
    self.title = title
    self.cancel = cancel
    self.under = under
    self.otherWays = otherWays
    self.wait = wait
  }
}
