/// The question asked before leaving the Mac shown for another, or for the pair page.
public struct SwitchPromptState: Equatable, Sendable {
  /// "Leave Studio for Office?", or "Leave Studio to pair another device?".
  public var title: String
  /// "One device at a time: Studio is told you left.".
  public var line: String
  /// "Stay", which Esc answers.
  public var stay: String
  /// "Switch", or "Leave" for the pair page, which Return answers.
  public var confirm: String

  /// Creates the prompt.
  public init(title: String, line: String, stay: String, confirm: String) {
    self.title = title
    self.line = line
    self.stay = stay
    self.confirm = confirm
  }
}
