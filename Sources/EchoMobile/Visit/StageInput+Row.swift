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
    case .fitted(let pages):
      keys.row { $0.fitted(pages, held: $1) }
    case .paste(let text):
      paste(text)
    }
  }

  /// More: the keys row's next page shows, and from the last the first, every key of it still down coming up.
  func turnPage() {
    keys.row { $0.turnPage(held: $1) }
  }

  /// The keys row hid: every key it holds comes up, its latches and Switch Apps' ⌘ too, and it shows its first page
  /// when it comes back.
  func rowHidden() {
    keys.row { $0.hidden(held: $1) }
  }

  // The row's Paste read `text` from this device's clipboard, as the person tapped the system's own paste button: the
  // text goes to the Mac ahead of ⌘V with the latched modifiers, as the stage's own paste sends it, then V's up, then
  // the modifiers held once come up, each waiting behind the paste being read.
  private func paste(_ text: String) {
    guard let visit, let pasted = keys.rowPaste() else {
      return
    }
    clipboard.pasting(text)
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
