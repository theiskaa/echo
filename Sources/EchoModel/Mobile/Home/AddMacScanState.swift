/// How the page for adding a Mac on iOS offers to scan, where the device can: what to do on the Mac, and Scan Code; or,
/// while the camera can't scan, the other ways to add a Mac, and in the button's place why, with Open Settings where
/// the person can change that.
public struct AddMacScanState: Equatable, Sendable {
  /// "On your Mac, open Echo's menu, turn on Share this Mac, choose Pair iPhone or iPad, and scan the code it
  /// shows."; while the camera can't scan, the other ways to add a Mac.
  public var line: String
  /// "Scan Code", the button.
  public var scan: String
  /// Why Echo can't use the camera, in the button's place; nil while it can, or hasn't asked yet.
  public var note: String?
  /// "Open Settings", under ``note``; nil where the person can't turn the camera on for Echo.
  public var openSettings: String?

  /// Creates the offer.
  public init(line: String, scan: String, note: String?, openSettings: String?) {
    self.line = line
    self.scan = scan
    self.note = note
    self.openSettings = openSettings
  }
}
