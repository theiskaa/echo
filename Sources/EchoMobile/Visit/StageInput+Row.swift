import CoreGraphics
import EchoUI

extension StageInput {
  /// A key of the keys row: a finger landed on it, lifted, or its touch ended with no lift; or VoiceOver, Full Keyboard
  /// Access or Switch Control pressed it. Its keys go to the Mac as the keyboard's do.
  ///
  /// - Parameters:
  ///   - event: What happened.
  ///   - time: When, on the stage's clock.
  func row(_ event: KeyRowEvent, at time: Duration) {
    switch event {
    case .press(let key):
      toggles(keys.row { $0.press(key, at: time, held: $1) })
    case .lift(let key):
      toggles(keys.row { $0.lift(key, at: time, held: $1) })
    case .cancel(let key):
      toggles(keys.row { $0.cancel(key, held: $1) })
    case .activate(let key):
      toggles(keys.row { $0.activate(key, held: $1) })
    case .slide(let translation):
      toggles(keys.row { $0.slide(translation, held: $1) })
    case .openSystemSettings:
      // Echo's page in the system's Settings opens through the window; nothing goes to the Mac.
      break
    }
  }

  /// More: its tray opens above the keys row, or closes.
  func toggleTray() {
    keys.row { row, _ in
      row.toggleTray()
      return []
    }
  }

  /// A finger landed on the row's Paste: its first lift pastes.
  func armPaste() {
    keys.armRowPaste()
  }

  /// The finger on the row's Paste lifted: whether it pastes, as only the first lift after it landed does, so the
  /// lift a tap sends twice pastes once.
  ///
  /// - Returns: Whether it pastes.
  func takePaste() -> Bool {
    keys.takeRowPaste()
  }

  /// More's tray closes, as the person touched the picture or the Keyboard key.
  func closeTray() {
    keys.row { row, _ in
      row.closeTray()
      return []
    }
  }

  /// The keys row hid: every key it holds comes up, its latches and Switch Apps' ⌘ too, and More's tray is closed when
  /// it comes back.
  func rowHidden() {
    keys.row { $0.hidden(held: $1) }
  }

  /// The row's Paste: what was copied here is read now, in the person's tap, which iOS may ask them to allow, and goes
  /// to the Mac ahead of ⌘V with the latched modifiers, as the stage's own paste sends it, then V's up, then the
  /// modifiers held once come up, each waiting behind the paste being read. When nothing was copied, or the person
  /// didn't allow the read, nothing goes. A copy marked private is never read, and the ⌘V pastes what the Mac holds.
  func pasteFromRow() {
    guard let visit, controlling, clipboard.pastingFromRow(), let pasted = keys.rowPaste() else {
      return
    }
    visit.paste(pasted.down)
    visit.input(.key(pasted.up))
    keys.row { $0.use(held: $1) }
  }

  // The control shortcut, typed on the row, takes control or gives it back.
  private func toggles(_ outcome: StageKeys.Outcome) {
    if outcome == .toggle {
      events.toggle()
    }
  }
}
