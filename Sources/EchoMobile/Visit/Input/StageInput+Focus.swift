import EchoWire

extension StageInput {
  /// Whether the on-screen keyboard follows the Mac's text fields: while controlling and taking the keys, with no
  /// hardware keyboard attached.
  var followsFields: Bool {
    controlling && takesKeys && !hardwareKeyboard
  }

  /// Whether the view follows the Mac's caret while the person types, whatever keyboard they type on: while
  /// controlling and taking the keys, zoomed past Fit.
  var followsCaret: Bool {
    controlling && takesKeys && zoomed
  }

  /// The Mac's focus as heard: focus newly placed, or on something that takes no typing or that its app won't name,
  /// means the text the keyboard could fix and the waiting text's place are no longer known, so the one is forgotten
  /// and the other never goes by itself. The first report of a session only says where things stand. A password field
  /// holds the input to its rules; a field the app won't name leaves that as it was.
  ///
  /// - Parameter focus: The focus.
  func fieldHeard(_ focus: Focus) {
    defer { focusTurn = focus.turn }
    let turned = focusTurn.map { $0 != focus.turn } ?? false
    if turned || focus.field == .unknown || focus.field == .notText {
      forgetTail()
      typedMayMove()
    }
    if focus.field != .unknown {
      secret = focus.field == .secret
    }
  }

  /// A new session began, whose turns count from the start again: where the waiting text goes is no longer known.
  func focusStartsOver() {
    focusTurn = nil
    typedMayMove()
  }

  // Tells the visit whether the stage wants the Mac's focus, as that changes: for the on-screen keyboard to follow the
  // Mac's text fields, for a zoomed view to follow the caret, or, while typing here at all, as with a hardware keyboard
  // writing a line, to know a password field, where nothing may wait in sight.
  func askForFocus() {
    let wanted = followsFields || followsCaret || (controlling && takesKeys && typing)
    guard wanted != focusWanted else {
      return
    }
    focusWanted = wanted
    events.focusWanted(wanted)
  }
}
