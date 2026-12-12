/// The first section of the page for adding a Mac on iOS: one row that says what is scanned, with Scan, or in its
/// place why Echo can't use the camera, with Open Settings where the person can change that.
public struct ScanSectionState: Equatable, Sendable {
  /// "Scan", the section's title and its button.
  public var title: String
  /// "The code Echo shows on your Mac", the row's words.
  public var code: String
  /// Why Echo can't use the camera, in the row's place; nil while it can, or hasn't asked yet.
  public var note: String?
  /// "Open Settings", under ``note``; nil where the person can't turn the camera on for Echo.
  public var openSettings: String?
  /// Where the Mac shows its code, and that only a Mac the person is at can be scanned, under the section.
  public var footnote: String

  /// Creates the section.
  public init(title: String, code: String, note: String?, openSettings: String?, footnote: String) {
    self.title = title
    self.code = code
    self.note = note
    self.openSettings = openSettings
    self.footnote = footnote
  }
}
