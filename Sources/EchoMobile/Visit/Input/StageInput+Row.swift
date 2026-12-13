import CoreGraphics
import EchoUI

extension StageInput {
  /// A key of the keys row: a finger landed on it, lifted, or its touch ended with no lift; or VoiceOver, Full Keyboard
  /// Access or Switch Control pressed it; or, in a middle that scrolls, a finger landed on it and its press waits. Its
  /// keys go to the Mac as the keyboard's do, and after one Delete deletes nothing already typed from here. More
  /// opens or closes its tray, the Keyboard key closes it and shows or hides the on-screen keyboard, and a system
  /// action's key asks the Mac for it as the finger lands.
  ///
  /// - Parameters:
  ///   - event: What happened.
  ///   - time: When, on the stage's clock.
  func row(_ event: KeyRowEvent, at time: Duration) {
    switch event {
    case .press(.more), .activate(.more):
      toggleTray()
    case .press(.keyboard), .activate(.keyboard):
      closeTray()
      toggleKeyboard()
    case .press(let key) where linesRow(key), .activate(let key) where linesRow(key):
      lineRowKeys.insert(key)
    case .lift(let key) where lineRowKeys.contains(key), .cancel(let key) where lineRowKeys.contains(key):
      lineRowKeys.remove(key)
    case .press(let key), .activate(let key):
      forgetTail()
      if key == .switchApps {
        typedMayMove()
      }
      if let action = KeyRowPresses.action(key) {
        systemAction(action)
      } else if case .press = event {
        toggles(keys.row { $0.press(key, at: time, held: $1) })
      } else {
        toggles(keys.row { $0.activate(key, held: $1) })
      }
    case .lift(let key):
      toggles(keys.row { $0.lift(key, at: time, held: $1) })
    case .cancel(let key):
      toggles(keys.row { $0.cancel(key, held: $1) })
    case .slide(let translation):
      toggles(keys.row { $0.slide(translation, held: $1) })
    case .landed(let key):
      keys.row { row, _ in
        row.landed(key, at: time)
        return []
      }
    case .openSystemSettings, .pasteMacCopy, .middleStart, .laidOut, .nudged:
      // The window's own: nothing goes to the Mac.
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

  // While a line waits in Line, the row's keys that type or edit write it, or do nothing, never reaching the Mac:
  // Delete deletes in the line, Space types one, Return inserts it; Tab, the arrows and the other editing keys stay
  // with it. Modifiers, More, the keyboard, Paste and the system's actions are as ever.
  private func linesRow(_ key: KeyRowKey) -> Bool {
    guard line, typing, !secret, !buffer.unsent.isEmpty || buffer.marked != nil else {
      return false
    }
    switch key {
    case .delete: typeDelete()
    case .space: type(" ")
    case .returnKey: type("\n")
    case .escape, .tab, .left, .right, .up, .down, .arrows, .forwardDelete, .home, .end, .pageUp, .pageDown,
      .function, .shortcut:
      break
    default: return false
    }
    return true
  }
}
