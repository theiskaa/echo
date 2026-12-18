/// The two links at the foot of a paired Mac's page on iOS: Rename…, which opens the editor of its name and icon, and
/// Forget, which asks first.
public struct MacLinksState: Equatable, Sendable {
  /// "Rename…".
  public var rename: String
  /// "Forget", the link and the question's answer.
  public var forget: String
  /// The Mac as Forget asks about it.
  public var mac: RememberedMac

  /// Creates the links.
  public init(rename: String, forget: String, mac: RememberedMac) {
    self.rename = rename
    self.forget = forget
    self.mac = mac
  }
}
