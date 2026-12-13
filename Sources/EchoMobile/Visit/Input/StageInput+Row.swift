import CoreGraphics
import EchoUI

extension StageInput {
  /// A key of the keys row: a finger landed on it, lifted, or its touch ended with no lift; or VoiceOver, Full Keyboard
  /// Access or Switch Control pressed it; or, in a middle that scrolls, a finger landed on it and its press waits. Its
  /// keys go to the Mac as the keyboard's do, and after one Delete deletes nothing already typed from here. More
  /// opens or closes its tray, the Keyboard key closes it and shows or hides the on-screen keyboard, and a system
  /// action's key asks the Mac for it as the finger lands. ⌘ held still opens the panel of the Mac's commands, whose
  /// command under its finger, or tapped, goes as its keys.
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
    case .lift(let key) where lineRowKeys.contains(key), .cancel(let key) where lineRowKeys.contains(key):
      lineRowKeys.remove(key)
    case .slide where lineRowKeys.contains(.arrows):
      // The joystick's press went into the line, so none of its arrows goes to the Mac.
      break
    case .slide where typing && lineWaits:
      // A line began under the joystick: an arrow it held comes up, and none goes down while the line waits.
      toggles(keys.row { $0.slide(.zero, held: $1) })
    case .press(let key), .activate(let key):
      // A key that writes the line, or stays with it, never reaches the Mac. Only a finger's press waits for its lift
      // here: an activation is down and up together.
      if lines(key) {
        if case .press = event {
          lineRowKeys.insert(key)
        }
        break
      }
      forgetTail()
      // Switch Apps and Spotlight take the Mac's focus elsewhere, so a line waiting never goes there by itself.
      if key == .switchApps || key == .spotlight {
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
    case .moved(let key, let point):
      keys.row { row, _ in
        row.moved(key, to: point)
        return []
      }
    case .commandsLaidOut(let frames):
      keys.row { row, _ in
        row.panelLaidOut(frames)
        return []
      }
    case .command(let command):
      keys.row { row, _ in
        row.choose(command)
        return []
      }
    case .showCommands:
      keys.row { row, _ in
        row.showPanel()
        return []
      }
    case .closeCommands:
      keys.row { row, _ in
        row.closePanel()
        return []
      }
    case .landed(let key):
      keys.row { row, _ in
        row.landed(key, at: time)
        return []
      }
    case .openSystemSettings, .pasteMacCopy, .middleStart, .laidOut, .nudged:
      // The window's own: nothing goes to the Mac.
      break
    }
    // A command chosen on the panel, tapped or lifted on, goes, and may move the Mac's focus from where waiting text
    // was typed for.
    if let command = keys.takeCommand() {
      forgetTail()
      typedMayMove()
      toggles(keys.run(command))
    }
    keys.armPanel(now: time)
  }

  /// A finger on the pad slid while the keys row's Switch Apps is held: the Mac's switcher steps, an app for each
  /// ``SwitcherSlide/step`` across, each step felt as a picker's.
  ///
  /// - Parameter across: How far it slid across since it was last told, in points: right is positive.
  func slideSwitcher(by across: CGFloat) {
    note(.touch)
    let slid = keys.slideSwitcher(by: across)
    toggles(slid.outcome)
    for _ in 0..<slid.steps {
      haptics.feel(.appStep)
    }
  }

  /// The stroke on the pad that stepped the Mac's switcher ended: the next counts afresh.
  func switcherStrokeEnded() {
    keys.row { row, _ in
      row.switcherStrokeEnded()
      return []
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
  private func lines(_ key: KeyRowKey) -> Bool {
    guard typing, lineWaits else {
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
