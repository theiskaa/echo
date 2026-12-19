import EchoWire

extension Focus.Field {
  /// Judges whether the focused element takes typing from what it says of itself through Accessibility, read without
  /// its value: a password field, text, or neither. A text area counts whether or not its text can be set, as a
  /// terminal's can't. Pure.
  ///
  /// - Parameters:
  ///   - role: Its role, as `AXTextField`.
  ///   - subrole: Its subrole, as `AXSecureTextField`; empty for none.
  ///   - settable: Whether its value can be set, asked without reading it.
  ///   - selects: Whether it has a selected text range.
  ///   - editableAncestor: Whether it sits in an editable ancestor, as WebKit's `contenteditable` text does; asked
  ///     only when nothing else says it takes text.
  init(
    role: String,
    subrole: String = "",
    settable: Bool = false,
    selects: Bool = false,
    editableAncestor: @autoclosure () -> Bool = false
  ) {
    if subrole == "AXSecureTextField" {
      self = .secret
      return
    }
    switch role {
    case "AXTextField", "AXTextArea":
      self = .text
    case "AXComboBox":
      self = settable ? .text : .notText
    default:
      self = (selects && settable) || editableAncestor() ? .text : .notText
    }
  }
}
