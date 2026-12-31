/// What the page for adding a Mac says where the Macs found would be, while there is none: that a look is under way, or
/// that it found none, and what to do on the Mac.
public struct AddMacNoneState: Equatable, Sendable {
  /// "Looking for your devices…", or "No other devices found".
  public var title: String
  /// "On the device you want to see, open Echo and turn on sharing.".
  public var detail: String

  /// Creates the words.
  public init(title: String, detail: String) {
    self.title = title
    self.detail = detail
  }
}
