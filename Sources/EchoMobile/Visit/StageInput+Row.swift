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

  // The control shortcut, typed on the row, takes control or gives it back.
  private func toggles(_ outcome: StageKeys.Outcome) {
    if outcome == .toggle {
      events.toggle()
    }
  }
}
