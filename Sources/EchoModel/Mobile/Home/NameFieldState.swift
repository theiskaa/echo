/// The field this device's name is typed in: what it is for, what is typed, and the name kept while nothing is.
public struct NameFieldState: Equatable, Sendable {
  /// "Studio will see this iPad as", or "Name" in Settings.
  public var label: String
  /// What is typed.
  public var text: String
  /// "iPad", shown while nothing is typed.
  public var placeholder: String

  /// Creates the field.
  public init(label: String, text: String, placeholder: String) {
    self.label = label
    self.text = text
    self.placeholder = placeholder
  }
}
