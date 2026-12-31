import CoreGraphics
import EchoFront
import EchoWire

/// The Mac's focus: what the view, Echo's keyboard and the typing do as it moves.
extension StagePane {
  /// The Mac's focus as it is now, while the stage wants it: a zoomed view follows the caret while the person types,
  /// the input is for a password at once whenever the field the app names is one, whatever the keyboard, and focus
  /// newly placed keeps the waiting text from going by itself (``StageInput/fieldHeard(_:)``). While the
  /// on-screen keyboard follows the Mac's fields, it comes or goes once the focus settles, as ``FieldKeyboard`` says,
  /// by changing only the input's typing, and coming, it keeps the caret clear, as the place the person works. It
  /// doesn't come over a window just opened, which shows whole until they tap a field in it. With a hardware keyboard
  /// it neither comes nor goes, and the focus is only where things stand.
  ///
  /// - Parameter focus: The focus.
  func heard(_ focus: Focus) {
    guard input.focusWanted else {
      return
    }
    if input.focusTurn.map({ $0 != focus.turn }) ?? false {
      input.clickAim.focusMoved()
    }
    // A caret is a place on the display the Mac posts to, which, while another is asked for, may not be the one shown.
    let caret = input.fence.awaits ? nil : focus.placedCaret
    if !input.fence.awaits {
      caretFollow.heard(caret, turn: focus.turn, at: input.elapsed())
      caretHeard(caret)
    }
    input.fieldHeard(focus)
    guard input.followsFields else {
      input.fieldKeyboard.stands(focus)
      return
    }
    guard let wait = input.fieldKeyboard.heard(focus, at: input.elapsed()) else {
      return
    }
    focusTimer?.cancel()
    focusTimer = after(wait) { $0.settleFocus(caret: caret) }
  }

  // The focus settled: the keyboard comes or goes, unless it stopped following the Mac's fields meanwhile.
  private func settleFocus(caret: Region?) {
    guard input.followsFields else {
      return
    }
    let busy = input.typed.drafts || input.listens
    switch input.fieldKeyboard.due(at: input.elapsed(), up: input.typing, busy: busy) {
    case .show where input.typing || !input.clickAim.openedWindow:
      // The picture shows the whole display, so the caret's share of the display is its share of the picture.
      if !input.typing, let caret {
        let x = Pointer.share(caret.x) + Pointer.share(caret.width) / 2
        place(CGPoint(x: x, y: Pointer.share(caret.y) + Pointer.share(caret.height) / 2), in: Self.unit)
      }
      input.typing = true
    case .hide:
      keyboardWent(byPerson: false)
      input.typing = false
    case .show, nil:
      break
    }
  }
}
