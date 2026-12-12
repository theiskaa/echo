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

  // Tells the visit whether the stage wants the Mac's focus, as that changes: for the on-screen keyboard to follow the
  // Mac's text fields, or for a zoomed view to follow the caret.
  func askForFocus() {
    let wanted = followsFields || followsCaret
    guard wanted != focusWanted else {
      return
    }
    focusWanted = wanted
    events.focusWanted(wanted)
  }
}
