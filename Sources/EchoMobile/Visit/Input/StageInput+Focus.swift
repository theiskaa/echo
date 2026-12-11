import CoreGraphics
import EchoWire

extension StageInput {
  /// Whether the stage wants to hear the Mac's focus: while controlling and taking the keys, with no hardware keyboard
  /// attached, so the on-screen keyboard can follow the Mac's text fields.
  var wantsFocus: Bool {
    controlling && takesKeys && !hardwareKeyboard
  }

  /// The Mac's focus as it is now: the on-screen keyboard comes or goes once it settles, as ``FieldKeyboard`` says, by
  /// changing only ``typing``, and is for a password at once whenever the field the app names is one; who takes the
  /// keys follows on the main actor's next turn.
  ///
  /// - Parameter focus: The focus.
  func heard(_ focus: Focus) {
    guard focusWanted else {
      return
    }
    focusCaret = focus.caret
    if focus.field != .unknown {
      secret = focus.field == .secret
    }
    guard let due = fieldKeyboard.heard(focus, at: elapsed()) else {
      return
    }
    focusWait?.cancel()
    // Unstructured: a wait that acts only while the input stands; a newer focus, or focus no longer wanted, cancels it.
    focusWait = Task { [weak self, clock, elapsed] in
      guard (try? await clock.sleep(for: due - elapsed())) != nil, !Task.isCancelled else {
        return
      }
      self?.settleFocus()
    }
  }

  /// A new session began: its first focus only says where things stand.
  func newFocusSession() {
    focusWait?.cancel()
    fieldKeyboard.startOver()
  }

  // Tells the visit whether the stage wants the Mac's focus, as that changes; each time it starts over.
  func askForFocus() {
    let wanted = wantsFocus
    guard wanted != focusWanted else {
      return
    }
    focusWanted = wanted
    newFocusSession()
    events.focusWanted(wanted)
  }

  private func settleFocus() {
    let busy = typed.shows || hold.dictating
    switch fieldKeyboard.due(at: elapsed(), up: typing, busy: busy) {
    case .show:
      // The picture shows the whole display, so the caret's share of the display is its share of the picture.
      if !typing, let caret = focusCaret {
        let x = Pointer.share(caret.x) + Pointer.share(caret.width) / 2
        caretPlaced(CGPoint(x: x, y: Pointer.share(caret.y) + Pointer.share(caret.height) / 2))
      }
      typing = true
    case .hide:
      typing = false
    case nil:
      break
    }
  }
}
