import CoreGraphics
import EchoUI
import EchoWire

extension StageKeys {
  /// The row's modifiers as their keys draw them: ⌘ locked while Switch Apps holds it.
  var latches: [KeyRowKey: Latch] {
    row.shown
  }

  /// Whether Switch Apps from the row holds ⌘ while the Mac's switcher shows.
  var isSwitching: Bool {
    row.isSwitching
  }

  /// A finger landed on a key of the row: it goes down.
  ///
  /// - Parameters:
  ///   - key: The key.
  ///   - time: When, on the stage's clock.
  /// - Returns: What it did.
  @discardableResult
  func rowPressed(_ key: KeyRowKey, at time: Duration) -> Outcome {
    guard isControlling else {
      return .handled
    }
    return sendRow(row.press(key, at: time, held: heldModifiers))
  }

  /// The finger on a key of the row lifted, or its press ended: it comes up.
  ///
  /// - Parameters:
  ///   - key: The key.
  ///   - time: When, on the stage's clock.
  /// - Returns: What it did.
  @discardableResult
  func rowLifted(_ key: KeyRowKey, at time: Duration) -> Outcome {
    guard isControlling else {
      return .handled
    }
    return sendRow(row.lift(key, at: time, held: heldModifiers))
  }

  /// The finger on the row's arrow pad slid.
  ///
  /// - Parameter translation: How far it is from where it landed.
  /// - Returns: What it did.
  @discardableResult
  func rowSlid(_ translation: CGSize) -> Outcome {
    guard isControlling else {
      return .handled
    }
    return sendRow(row.slide(translation, held: heldModifiers))
  }

  /// VoiceOver, Full Keyboard Access or Switch Control pressed a key of the row.
  ///
  /// - Parameter key: The key.
  /// - Returns: What it did.
  @discardableResult
  func rowActivated(_ key: KeyRowKey) -> Outcome {
    guard isControlling else {
      return .handled
    }
    return sendRow(row.activate(key, held: heldModifiers))
  }

  /// The row's Paste, which read what was copied here: Switch Apps' ⌘ goes up first, and nothing repeats.
  ///
  /// - Returns: The V going down with ⌘ and the latched modifiers, to send once the copy has gone, and its up after
  ///   it; nil while watching.
  func rowPaste() -> (down: Key, up: Key)? {
    guard isControlling, let paste = row.paste(held: heldModifiers) else {
      return nil
    }
    repeater.stop()
    sendRow(paste.before)
    return (paste.down, paste.up)
  }

  /// The row turned to another page: every key of it still down comes up.
  func rowPaged() {
    sendRow(row.paged(held: heldModifiers))
  }

  /// The row hid: every key it holds comes up, its latches and Switch Apps' ⌘ too.
  func rowHidden() {
    sendRow(row.hidden(held: heldModifiers))
  }

  /// A click or a scroll began on the picture: Switch Apps' ⌘ goes up first, and a finger on a modifier holds it.
  func interrupted() {
    sendRow(row.interrupt(held: heldModifiers))
  }

  /// A click on the picture while Switch Apps holds ⌘ picks the app under the pointer: ⌘ goes up.
  func endSwitch() {
    sendRow(row.endSwitch(held: heldModifiers))
  }

  /// A key ended, a click came up or a scroll ended: each modifier the row held once goes up.
  func used() {
    sendRow(row.use(held: heldModifiers))
  }
}
