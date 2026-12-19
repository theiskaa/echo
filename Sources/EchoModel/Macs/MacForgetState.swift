/// Forget… for a Mac opened from this device, on its page and in its row's menu: the words that start it, the answer
/// that confirms it, and the Mac as the question asks about it.
public struct MacForgetState: Equatable, Sendable {
  /// "Forget…".
  public var title: String
  /// "Forget", the question's answer.
  public var confirm: String
  /// The Mac, with what the question asks and says and what forgetting it sends.
  public var mac: RememberedMac

  /// Creates the state.
  public init(title: String, confirm: String, mac: RememberedMac) {
    self.title = title
    self.confirm = confirm
    self.mac = mac
  }
}
