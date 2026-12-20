/// A question asked before something is undone, as a dialog asks it.
public struct QuestionState: Equatable, Sendable {
  /// "Reset the keys row?"
  public var title: String
  /// What it does.
  public var message: String
  /// "Reset", "Delete".
  public var confirm: String
  /// "Cancel".
  public var cancel: String

  /// Creates the question.
  public init(title: String, message: String, confirm: String, cancel: String) {
    self.title = title
    self.message = message
    self.confirm = confirm
    self.cancel = cancel
  }
}
