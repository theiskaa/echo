/// How the page for adding a Mac on iOS offers to scan, where the device can: the row that opens the camera; or, while
/// the camera can't scan, why in that row's place, with Open Settings where the person can change that.
public struct AddMacScanState: Equatable, Sendable {
  /// "Scan its code", the row.
  public var scan: String
  /// Why Echo can't use the camera, in the row's place; nil while it can, or hasn't asked yet.
  public var note: String?
  /// "Open Settings", under ``note``; nil where the person can't turn the camera on for Echo.
  public var openSettings: String?

  /// Creates the offer.
  public init(scan: String, note: String?, openSettings: String?) {
    self.scan = scan
    self.note = note
    self.openSettings = openSettings
  }
}
