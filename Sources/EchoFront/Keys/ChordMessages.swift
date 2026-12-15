import EchoWire

/// A command's keys as the messages that send it once to a Mac that holds nothing of this device's: the left key of
/// each of its modifiers down in Apple's order, ⌃ ⌥ ⇧ ⌘, then its letter, typed as the Mac's layout types it, or its
/// key where it has none, and the modifiers up in turn, so it goes with its own modifiers alone. Pure.
package enum ChordMessages {
  /// The messages.
  ///
  /// - Parameters:
  ///   - letter: The command's letter, as "f"; nil where it has none.
  ///   - code: The key pressed where it has no letter, as Tab.
  ///   - modifiers: The modifiers it goes with.
  ///   - staying: What stays on at the Mac with no key held, as Caps Lock switched on there: its last key carries it,
  ///     so the Mac's modifiers are as before after it, while the command itself goes with its own alone.
  /// - Returns: The messages, in order.
  package static func messages(
    letter: Character?,
    code: UInt16,
    modifiers: Modifiers,
    staying: Modifiers = []
  ) -> [InputMessage] {
    let pressed = order.filter { modifiers.contains($0.modifier) }
    var held = Modifiers()
    var messages: [InputMessage] = []
    let press = { (code: UInt16, down: Bool) in
      if let key = Key(code: code, down: down, modifiers: held) {
        messages.append(.key(key))
      }
    }
    for side in pressed {
      held.insert(side.modifier)
      press(side.code, true)
    }
    if let letter, let text = TypedText(String(letter)) {
      messages.append(.text(text))
    } else {
      press(code, true)
      press(code, false)
    }
    for side in pressed.reversed() {
      held.remove(side.modifier)
      press(side.code, false)
    }
    if case .key(let last) = messages.last, let after = Key(code: last.code, down: last.down, modifiers: staying) {
      messages[messages.count - 1] = .key(after)
    }
    return messages
  }

  // The left key of each modifier, in Apple's order.
  private static let order: [(code: UInt16, modifier: Modifiers)] = [
    (KeyCode.leftControl, .control), (KeyCode.leftOption, .option), (KeyCode.leftShift, .shift),
    (KeyCode.leftCommand, .command),
  ]
}
