/// The card the page for adding a Mac on iOS opens with, where the device can scan: what to do on the Mac, what
/// happens then, and Scan Code, or in the button's place why Echo can't use the camera, with Open Settings where the
/// person can change that.
public struct ScanHeroState: Equatable, Sendable {
  /// "On your Mac, open Echo's menu and choose Pair iPhone or iPad."
  public var lead: String
  /// "Scan the code it shows, then click Allow on the Mac."
  public var detail: String
  /// "Scan Code", the card's button.
  public var scan: String
  /// Why Echo can't use the camera, in the button's place; nil while it can, or hasn't asked yet.
  public var note: String?
  /// "Open Settings", under ``note``; nil where the person can't turn the camera on for Echo.
  public var openSettings: String?

  /// Creates the card.
  public init(lead: String, detail: String, scan: String, note: String?, openSettings: String?) {
    self.lead = lead
    self.detail = detail
    self.scan = scan
    self.note = note
    self.openSettings = openSettings
  }
}
