import EchoWire

extension StageInput {
  /// Whether the on-screen keyboard follows the Mac's text fields: while controlling and taking the keys, with no
  /// hardware keyboard attached, and not while the person talks to type, whose three keys it would push away.
  var followsFields: Bool {
    controlling && takesKeys && !hardwareKeyboard && endTalk == nil
  }

  /// The Mac's focus as heard: focus newly placed, or on something that takes no typing or that its app won't name,
  /// means the text the keyboard could fix and the waiting text's place are no longer known, so the one is forgotten
  /// and the other never goes by itself. A text field newly placed over a pause may be where a Tab sent just before
  /// took the focus, so there the picture coming back says whether what waits may go elsewhere. The first report of a
  /// session only says where things stand. A password field holds the input to its rules; a field the app won't name
  /// leaves that as it was.
  ///
  /// - Parameter focus: The focus.
  func fieldHeard(_ focus: Focus) {
    defer { focusTurn = focus.turn }
    let turned = focusTurn.map { $0 != focus.turn } ?? false
    let unnamed = focus.field == .unknown || focus.field == .notText
    if turned || unnamed {
      forgetTail(turned ? .move : .pause, settling: false)
    }
    words.buffer.dictatesWhole = focus.field == .notText
    if turned && !(words.hold.paused && focus.field == .text) || unnamed {
      typedMayMove()
    }
    words.hold.fieldHeard(focus.field, turned: turned, at: elapsed())
    if focus.field != .unknown {
      secret = focus.field == .secret
    }
    showTyped()
  }

  /// A new session began, whose turns count from the start again: where the text sent before and the waiting text go is
  /// no longer known.
  func focusStartsOver() {
    focusTurn = nil
    words.hold.aheadMoves()
    forgetTail(.move, settling: false)
    typedMayMove()
  }

  // Tells the visit whether the stage wants the Mac's focus, as that changes: as long as the person controls and the
  // stage takes the keys, whatever keyboard they type on. What is typed over a pause goes only where it was typed for,
  // and a password field, where nothing may wait in sight, has to be known; the on-screen keyboard follows the Mac's
  // text fields, and a zoomed view the caret. The Mac knows only from then on whether its focus moves, so typing a
  // pause finds on its way since before may go elsewhere. A pause control comes back from leaves it as it was: wanted
  // anew, the Mac's first report only says where things stand, not that the focus moved meanwhile.
  func askForFocus() {
    guard controlling || !controlReturns else {
      return
    }
    let wanted = controlling && takesKeys
    guard wanted != focusWanted else {
      return
    }
    focusWanted = wanted
    words.hold.mayMove(at: elapsed(), begun: true)
    events.focusWanted(wanted)
  }
}
