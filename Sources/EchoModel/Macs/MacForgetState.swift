/// An end to one way a Mac is paired, which asks first: Forget, on the page and in the row's menu of a Mac opened from
/// this device, or one of the two in the menu of its card in the Mac's Settings. The words that start it, the question
/// with what follows, the answer that ends it, and what that sends.
public struct MacForgetState: Equatable, Sendable {
  /// "Forget…", or "Don't Let It Open This Mac…".
  public var title: String
  /// "Forget Studio?".
  public var question: String
  /// Under the question: what follows.
  public var detail: String
  /// "Forget", the answer that ends it.
  public var confirm: String
  /// What the answer sends.
  public var event: SettingsEvent

  /// Creates the state.
  public init(title: String, question: String, detail: String, confirm: String, event: SettingsEvent) {
    self.title = title
    self.question = question
    self.detail = detail
    self.confirm = confirm
    self.event = event
  }
}
