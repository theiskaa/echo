/// The sheet that scans a Mac's code on iOS: its title, Cancel, and what stands under the camera.
public struct ScanSheetState: Equatable, Sendable {
  /// "Scan the Code".
  public var title: String
  /// "Cancel".
  public var cancel: String
  /// What stands under the camera.
  public var under: ScanUnder

  /// Creates the sheet.
  public init(title: String, cancel: String, under: ScanUnder) {
    self.title = title
    self.cancel = cancel
    self.under = under
  }
}
