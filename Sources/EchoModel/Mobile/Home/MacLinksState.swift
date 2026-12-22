/// The two rows at the foot of a paired Mac's page on iOS: Rename, which opens the editor of its name and icon, and
/// Forget This Mac, which asks first.
public struct MacLinksState: Equatable, Sendable {
  /// "Rename".
  public var rename: String
  /// "Forget This Mac".
  public var forgetMac: String
  /// "Forget", the question's answer.
  public var forget: String
  /// The Mac as Forget asks about it.
  public var mac: RememberedMac

  /// Creates the rows.
  public init(rename: String, forgetMac: String, forget: String, mac: RememberedMac) {
    self.rename = rename
    self.forgetMac = forgetMac
    self.forget = forget
    self.mac = mac
  }
}
