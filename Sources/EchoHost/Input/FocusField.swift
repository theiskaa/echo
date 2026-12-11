import EchoWire

/// What the focused element says of itself through Accessibility, read without its value, and whether it takes typing
/// as judged from that: a password field, text, or neither. A text area counts whether or not its text can be set, as a
/// terminal's can't. Pure.
struct FocusField: Equatable {
  /// Its role, as `AXTextField`.
  var role = ""
  /// Its subrole, as `AXSecureTextField`; empty for none.
  var subrole = ""
  /// Whether its value can be set, asked without reading it.
  var settable = false
  /// Whether it has a selected text range.
  var selects = false
  /// Whether it sits in an editable ancestor, as WebKit's `contenteditable` text does.
  var editableAncestor = false

  /// Whether it takes typing.
  var field: Focus.Field {
    if subrole == "AXSecureTextField" {
      return .secret
    }
    switch role {
    case "AXTextField", "AXTextArea":
      return .text
    case "AXComboBox":
      return settable ? .text : .notText
    default:
      return (selects && settable) || editableAncestor ? .text : .notText
    }
  }
}
