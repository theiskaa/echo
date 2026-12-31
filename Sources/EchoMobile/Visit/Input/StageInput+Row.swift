import CoreGraphics
import EchoFront
import EchoUI

extension StageInput {
  /// A key of the keys row: a finger landed on it, lifted, or its touch ended with no lift; or VoiceOver, Full Keyboard
  /// Access or Switch Control pressed it; or, in a middle that scrolls, a finger landed on it and its press waits. Its
  /// keys go to the Mac as the keyboard's do, and after one Delete deletes nothing already typed from here. More
  /// swaps the shortcut keys into the middle or back, All Keys opens the list of every key, a command goes once with
  /// its own keys alone, the Keyboard key shows or hides the on-screen keyboard as the finger lifts, so one that meant
  /// the arrows beside it can slide off, and a system action's key asks the Mac for it as it lifts. ⌘ held
  /// still opens the panel of the Mac's commands, whose command under its finger, or tapped, goes as its keys.
  ///
  /// - Parameters:
  ///   - event: What happened.
  ///   - time: When, on the stage's clock.
  /// - Returns: Whether the panel's Paste was chosen, which pastes what was copied here, as the row's Paste does: the
  ///   caller's to read and send.
  @discardableResult
  func row(_ event: KeyRowEvent, at time: Duration) -> Bool {
    switch event {
    case .press(.more), .activate(.more):
      toggleShortcuts()
    case .press(.allKeys), .activate(.allKeys):
      keys.row { row, _ in
        row.openAllKeys()
        return []
      }
    case .closeAllKeys:
      keys.row { row, _ in
        row.closeAllKeys()
        return []
      }
    case .press(.macCommand(let command)), .activate(.macCommand(let command)):
      run(command)
    case .closeCommands, .windows(.close):
      keys.row { row, _ in
        row.closeCards()
        return []
      }
    case .windows(.toggle):
      opensWindows()
    case .lift(.macCommand), .cancel(.macCommand), .favorite, .windows:
      // A command went whole as it was pressed, and the favorites and what the card of windows holds are the window's
      // own.
      break
    case .press(.keyboard):
      keyboardPressed()
    case .lift(.keyboard):
      toggleKeyboard()
    case .activate(.keyboard):
      keyboardPressed()
      toggleKeyboard()
    case .lift(let key) where lineRowKeys.contains(key), .cancel(let key) where lineRowKeys.contains(key):
      lineRowKeys.remove(key)
    case .slide where lineRowKeys.contains(.arrows):
      // The joystick's press went into the line, so none of its arrows goes to the Mac.
      break
    case .slide where lineEdits:
      // Line began under the joystick: an arrow it held comes up, and none goes down while Line owns the edits.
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
      forgetTail(gap(after: key))
      // A key straight to the Mac may move its focus from where waiting text was typed for, as a keyboard's does.
      if !key.isModifier {
        typedMayMove()
      }
      if let action = KeyRowPresses.action(key) {
        systemAction(action)
      } else if let typed = keys.typedShortcut(key) {
        // A shortcut of a character goes whole as it is pressed, as a command does.
        keys.run(typed.character, with: typed.modifiers)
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
    case .landed(let key):
      keys.row { row, _ in
        row.landed(key, at: time)
        return []
      }
    case .touchedDimmed:
      words.hold.acts(at: elapsed())
    case .closeTip, .openSystemSettings, .pasteMacCopy, .middleStart, .laidOut, .nudged, .endTalk,
      .fixWord:
      // The window's own, or the talk's: nothing goes to the Mac.
      break
    }
    // A command chosen on the panel, tapped or lifted on, goes; its Paste is the caller's.
    let chosen = keys.takeCommand()
    if let chosen, chosen != .paste {
      run(chosen)
    }
    keys.armPanel(now: time)
    return chosen == .paste
  }

  /// The card of the Mac's windows opens, or closes.
  func toggleWindows() {
    // The card needs the room Echo's keyboard takes; a hardware keyboard takes none, and its line may go on.
    if !row.windows, !hardwareKeyboard {
      // Also one that would come back by itself, now that the picture is uncovered.
      fieldKeyboard.personChose()
      typing = false
    }
    keys.row { row, _ in
      row.toggleWindows()
      return []
    }
  }

  // The Keyboard key went down: ⌘ held meanwhile was used.
  private func keyboardPressed() {
    keys.row { row, _ in
      row.keyboardPressed()
      return []
    }
  }

  // What a key of the row leaves between what was dictated and what is said next: the joystick's are arrows.
  private func gap(after key: KeyRowKey) -> DictatedText.Gap {
    let code = key == .arrows ? KeyCode.left : KeyRowCodes.code(key)
    return code.map(DictatedText.Gap.init(after:)) ?? .key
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

  /// More: the shortcut keys swap into the middle in place of the person's keys, or back.
  func toggleShortcuts() {
    keys.row { row, _ in
      row.toggleShortcuts()
      return []
    }
  }

  /// The keys row hid: every key it holds comes up, its latches and Switch Apps' ⌘ too, its keys down in the line are
  /// forgotten, and the person's keys stand in the middle when it comes back.
  func rowHidden() {
    lineRowKeys = []
    keys.row { $0.hidden(held: $1) }
  }

  // The control shortcut, typed on the row, takes control or gives it back.
  private func toggles(_ outcome: StageKeys.Outcome) {
    if outcome == .toggle {
      events.toggle()
    }
  }

  // While Line owns the edits, an empty line too, and in Live where what the keys write stays here
  // (``writesHere(_:)``), the row's keys that write do as the keyboard's, never reaching the Mac, one of the person's
  // shortcuts in Live too. In Line the others stay with it as well, and do nothing. Modifiers, More, the keyboard,
  // Paste and the system's actions are as ever.
  private func lines(_ key: KeyRowKey) -> Bool {
    if let written = WrittenPress(key, shortcuts: lineEdits ? [] : choice().shortcuts),
      lineEdits ? !written.isTab : writesHere(written)
    {
      write(written)
      return true
    }
    switch key {
    case .escape, .tab, .left, .right, .up, .down, .arrows, .home, .end, .pageUp, .pageDown, .function, .shortcut:
      return lineEdits
    default: return false
    }
  }
}
