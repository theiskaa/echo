import CoreGraphics
import EchoFront
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

struct KeyRowPressesTests {
  private func key(_ code: UInt16, _ down: Bool, _ modifiers: Modifiers = []) throws -> Key {
    try #require(Key(code: code, down: down, modifiers: modifiers))
  }

  // A tap on a key of the row: its down at `time`, its up a tenth of a second later.
  private func tap(_ row: inout KeyRowPresses, _ key: KeyRowKey, at time: Duration = .zero, held: Modifiers = [])
    -> [Key]
  {
    row.press(key, at: time, held: held) + row.lift(key, at: time + .milliseconds(100), held: held)
  }

  @Test("Esc, Tab, the arrows and the F-keys send their Mac codes with the latched modifiers")
  func codes() throws {
    var row = KeyRowPresses()
    _ = tap(&row, .command)
    _ = tap(&row, .command, at: .milliseconds(300))
    let expected: [(KeyRowKey, UInt16)] = [
      (.escape, 53), (.tab, 48), (.left, 123), (.right, 124), (.down, 125), (.up, 126), (.function(1), 122),
      (.function(12), 111), (.forwardDelete, 117), (.home, 115), (.end, 119), (.pageUp, 116), (.pageDown, 121),
    ]
    for (rowKey, code) in expected {
      #expect(try tap(&row, rowKey) == [key(code, true, .command), key(code, false, .command)])
    }
    let both: Modifiers = [.command, .shift]
    #expect(try tap(&row, .escape, held: .shift) == [key(53, true, both), key(53, false, both)])
  }

  @Test("a key goes down on touch and up on lift")
  func downAndUp() throws {
    var row = KeyRowPresses()
    #expect(try row.press(.down, at: .zero, held: []) == [key(125, true)])
    #expect(row.press(.down, at: .zero, held: []).isEmpty)
    #expect(try row.lift(.down, at: .seconds(2), held: []) == [key(125, false)])
    #expect(row.lift(.down, at: .seconds(2), held: []).isEmpty)
  }

  @Test("a press that is cancelled sends its up and stops repeating")
  func cancelled() throws {
    var row = KeyRowPresses()
    var repeats = KeyRepeat()
    for sent in row.press(.down, at: .zero, held: []) {
      repeats.note(sent, at: .zero)
    }
    #expect(try repeats.fire(at: .seconds(1)) == key(125, true))
    let up = row.cancel(.down, held: [])
    #expect(try up == [key(125, false)])
    for sent in up {
      repeats.note(sent, at: .seconds(1))
    }
    #expect(repeats.fire(at: .seconds(5)) == nil)
  }

  @Test("a once is used up at the next row key's up, not its down")
  func onceAtTheUp() throws {
    var row = KeyRowPresses()
    #expect(try tap(&row, .command) == [key(55, true, .command)])
    #expect(try row.press(.left, at: .seconds(1), held: []) == [key(123, true, .command)])
    #expect(row.modifiers == .command)
    #expect(try row.lift(.left, at: .seconds(2), held: []) == [key(123, false, .command), key(55, false)])
    #expect(row.modifiers.isEmpty)
    #expect(row.shown.latches[.command] == .off)
  }

  @Test("a row modifier's up never carries itself")
  func upWithoutItself() throws {
    var row = KeyRowPresses()
    _ = tap(&row, .shift)
    _ = tap(&row, .command)
    #expect(row.modifiers == [.command, .shift])
    #expect(try row.use(held: []) == [key(55, false, .shift), key(56, false)])
    _ = tap(&row, .option, at: .seconds(1))
    #expect(try tap(&row, .option, at: .seconds(3)) == [key(58, false)])
  }

  @Test("holding a modifier sends its down at the touch and its up at the lift")
  func holding() throws {
    var row = KeyRowPresses()
    #expect(try row.press(.option, at: .zero, held: []) == [key(58, true, .option)])
    #expect(row.shown.latches[.option] == .held)
    #expect(try row.press(.escape, at: .milliseconds(100), held: []) == [key(53, true, .option)])
    _ = row.lift(.escape, at: .milliseconds(150), held: [])
    #expect(try row.lift(.option, at: .milliseconds(200), held: []) == [key(58, false)])
    #expect(row.shown.latches[.option] == .off)
  }

  @Test("hiding the row lets up every row key still down")
  func hiding() throws {
    var row = KeyRowPresses()
    _ = tap(&row, .control)
    _ = row.press(.pageDown, at: .zero, held: [])
    _ = row.press(.shift, at: .zero, held: [])
    let ups = row.hidden(held: [])
    #expect(try ups == [key(121, false, [.control, .shift]), key(56, false, .control), key(59, false)])
    #expect(row.modifiers.isEmpty)
    #expect(row.lift(.pageDown, at: .seconds(1), held: []).isEmpty)
  }

  @Test("More swaps the shortcut keys in and back, and a latch made on the person's keys goes with a key after it")
  func swap() throws {
    var row = KeyRowPresses()
    _ = tap(&row, .command)
    row.toggleShortcuts()
    #expect(row.shown.swapped)
    #expect(row.shown.latches[.command] == .once)
    #expect(try tap(&row, .function(5)) == [key(96, true, .command), key(96, false, .command), key(55, false)])
    row.toggleShortcuts()
    #expect(!row.shown.swapped)
  }

  @Test("Paste sends a plain ⌘V whatever is latched or held, V's up with what stays down, and keeps the latches")
  func paste() throws {
    var row = KeyRowPresses()
    _ = tap(&row, .option)
    _ = tap(&row, .shift)
    let pasted = row.paste(held: .control)
    let paste = try #require(pasted)
    #expect(paste.before.isEmpty)
    #expect(try paste.down == key(KeyCode.v, true, .command))
    #expect(try paste.up == key(KeyCode.v, false, [.option, .shift, .control]))
    #expect(row.shown.latches[.option] == .once)
    #expect(row.shown.latches[.shift] == .once)
  }

  @Test("a tap on Switch Apps switches once, ⌘ down around its Tab")
  func switchApps() throws {
    var row = KeyRowPresses()
    #expect(
      try tap(&row, .switchApps) == [
        key(55, true, .command), key(48, true, .command), key(48, false, .command), key(55, false),
      ]
    )
    #expect(row.shown.latches[.command] == .off)
  }

  @Test("Switch Apps held keeps ⌘ down, and the next other input lets ⌘ go first")
  func switchAppsHeld() throws {
    var row = KeyRowPresses()
    #expect(
      try row.press(.switchApps, at: .zero, held: []) == [
        key(55, true, .command), key(48, true, .command), key(48, false, .command),
      ]
    )
    #expect(row.shown.latches[.command] == .locked)
    #expect(try row.press(.escape, at: .seconds(1), held: []) == [key(55, false), key(53, true)])
    #expect(row.shown.latches[.command] == .off)
  }

  @Test("a tap on ⌘ while switching apps lets ⌘ go and does nothing more")
  func commandEndsSwitching() throws {
    var row = KeyRowPresses()
    _ = row.press(.switchApps, at: .zero, held: [])
    #expect(try tap(&row, .command, at: .seconds(1)) == [key(55, false)])
    #expect(row.shown.latches[.command] == .off)
  }

  @Test("Switch Apps with ⇧ latched steps back")
  func stepsBack() throws {
    var row = KeyRowPresses()
    _ = tap(&row, .shift)
    _ = tap(&row, .shift, at: .milliseconds(300))
    #expect(
      try row.press(.switchApps, at: .seconds(1), held: []) == [
        key(55, true, [.command, .shift]), key(48, true, [.command, .shift]), key(48, false, [.command, .shift]),
      ]
    )
    #expect(row.shown.latches[.shift] == .locked)
  }

  @Test("Spotlight sends ⌘ Space and leaves the other latches")
  func spotlight() throws {
    var row = KeyRowPresses()
    _ = tap(&row, .option)
    #expect(
      try tap(&row, .spotlight, at: .seconds(1)) == [
        key(55, true, .command), key(49, true, .command), key(49, false, .command), key(55, false, .option),
      ]
    )
    #expect(row.shown.latches[.option] == .once)
  }

  @Test("the arrows' joystick presses the arrow it slides toward, and lets it up at the lift")
  func joystick() throws {
    var row = KeyRowPresses()
    #expect(row.press(.arrows, at: .zero, held: []).isEmpty)
    #expect(try row.slide(CGSize(width: 0, height: -12), held: []) == [key(126, true)])
    #expect(try row.slide(CGSize(width: 14, height: 0), held: []) == [key(126, false), key(124, true)])
    #expect(try row.lift(.arrows, at: .seconds(1), held: []) == [key(124, false)])
  }

  @Test("VoiceOver's press of a key sends its down and up together, and steps a modifier")
  func activation() throws {
    var row = KeyRowPresses()
    #expect(try row.activate(.tab, held: []) == [key(48, true), key(48, false)])
    #expect(try row.activate(.control, held: []) == [key(59, true, .control)])
    #expect(row.activate(.control, held: []).isEmpty)
    #expect(row.shown.latches[.control] == .locked)
    #expect(try row.activate(.control, held: []) == [key(59, false)])
  }

  @Test("one tap of Paste pastes once")
  func pasteOnce() {
    var row = KeyRowPresses()
    row.armPaste()
    let first = row.takePaste()
    let second = row.takePaste()
    #expect(first)
    #expect(!second)
  }

  @Test("Paste whose touch is cancelled, let go or hidden pastes nothing as it lifts")
  func pasteDisarmed() {
    var row = KeyRowPresses()
    row.armPaste()
    _ = row.cancel(.paste, held: [])
    let cancelled = row.takePaste()
    row.armPaste()
    row.letGo()
    let letGo = row.takePaste()
    row.armPaste()
    _ = row.hidden(held: [])
    let hidden = row.takePaste()
    #expect(!cancelled)
    #expect(!letGo)
    #expect(!hidden)
  }

  @Test("the person's keys come back and the list of every key closes as the row hides, and at a let go")
  func swapsBack() {
    var row = KeyRowPresses()
    row.toggleShortcuts()
    row.openAllKeys()
    #expect(row.shown.allKeys)
    _ = row.hidden(held: [])
    #expect(!row.shown.swapped)
    #expect(!row.shown.allKeys)
    row.toggleShortcuts()
    row.openAllKeys()
    row.letGo()
    #expect(!row.shown.swapped)
    #expect(!row.shown.allKeys)
  }

  @Test("the list of every key opens and closes when told, and leaves the shortcut keys swapped in")
  func allKeysOpens() {
    var row = KeyRowPresses()
    row.toggleShortcuts()
    row.openAllKeys()
    #expect(row.shown.allKeys)
    row.closeAllKeys()
    #expect(!row.shown.allKeys)
    #expect(row.shown.swapped)
  }

  @Test("an arrow going lights until its up, counted each time it goes and each time it repeats")
  func lit() {
    var row = KeyRowPresses()
    _ = row.press(.left, at: .zero, held: [])
    #expect(row.beat.lit == .left)
    #expect(row.beat.count == 1)
    row.repeated(123)
    row.repeated(124)
    #expect(row.beat.count == 2)
    _ = row.lift(.left, at: .seconds(1), held: [])
    #expect(row.beat.lit == nil)
    _ = row.press(.arrows, at: .seconds(2), held: [])
    _ = row.slide(CGSize(width: 0, height: -20), held: [])
    #expect(row.beat.lit == .up)
    #expect(row.beat.count == 3)
    _ = row.lift(.arrows, at: .seconds(3), held: [])
    #expect(row.beat.lit == nil)
  }

  @Test("only the arrows, ⌦, Page Up and Page Down repeat, never with ⌘; Esc, Tab, the F-keys, Home and End go once")
  func repeating() throws {
    for key: KeyRowKey in [.left, .right, .up, .down, .forwardDelete, .pageUp, .pageDown] {
      let code = try #require(KeyRowPresses.code(key))
      #expect(KeyRowPresses.repeats(try #require(Key(code: code, down: true, modifiers: .shift))))
      #expect(!KeyRowPresses.repeats(try #require(Key(code: code, down: true, modifiers: .command))))
      #expect(key.repeats)
    }
    for key: KeyRowKey in [.escape, .tab, .function(1), .function(12), .home, .end] {
      let code = try #require(KeyRowPresses.code(key))
      #expect(!KeyRowPresses.repeats(try #require(Key(code: code, down: true, modifiers: []))))
      #expect(!key.repeats)
    }
  }

  @Test("a touch on a modifier that ends with no lift lets it up and counts as no tap")
  func cancelledModifier() throws {
    var row = KeyRowPresses()
    _ = row.press(.shift, at: .zero, held: [])
    #expect(try row.cancel(.shift, held: []) == [key(56, false)])
    #expect(row.shown.latches[.shift] == .off)
    #expect(row.lift(.shift, at: .milliseconds(150), held: []).isEmpty)
    #expect(row.shown.latches[.shift] == .off)
  }

  @Test("a lift repeated sends nothing")
  func repeatedLift() throws {
    var row = KeyRowPresses()
    _ = row.press(.escape, at: .zero, held: [])
    #expect(try row.lift(.escape, at: .zero, held: []) == [key(53, false)])
    #expect(row.lift(.escape, at: .zero, held: []).isEmpty)
    _ = tap(&row, .control)
    #expect(row.lift(.control, at: .seconds(1), held: []).isEmpty)
    #expect(row.shown.latches[.control] == .once)
  }

  @Test("Switch Apps over a finger on ⌘ only taps Tab, shows ⌘ held, and leaves nothing down")
  func switchAppsUnderAFinger() throws {
    var row = KeyRowPresses()
    _ = row.press(.command, at: .zero, held: [])
    let tabs = row.press(.switchApps, at: .milliseconds(500), held: [])
    #expect(try tabs == [key(48, true, .command), key(48, false, .command)])
    #expect(!row.isSwitching)
    #expect(row.shown.latches[.command] == .held)
    #expect(row.lift(.switchApps, at: .milliseconds(600), held: []).isEmpty)
    #expect(try row.lift(.command, at: .milliseconds(900), held: []) == [key(55, false)])
    #expect(row.modifiers.isEmpty)
  }

  @Test("Switch Apps over a ⌘ locked only taps Tab, and ⌘ stays locked")
  func switchAppsUnderALock() throws {
    var row = KeyRowPresses()
    _ = tap(&row, .command)
    _ = tap(&row, .command, at: .milliseconds(300))
    #expect(try tap(&row, .switchApps, at: .seconds(1)) == [key(48, true, .command), key(48, false, .command)])
    #expect(!row.isSwitching)
    #expect(row.shown.latches[.command] == .locked)
  }

  @Test("ending Switch Apps lets ⌘ up and leaves it off, however it ends")
  func endingSwitchApps() throws {
    var row = KeyRowPresses()
    _ = row.press(.switchApps, at: .zero, held: [])
    #expect(try row.activate(.command, held: []) == [key(55, false)])
    #expect(row.shown.latches[.command] == .off)
    _ = row.press(.switchApps, at: .seconds(1), held: [])
    #expect(try row.endSwitch(held: []) == [key(55, false)])
    #expect(row.shown.latches[.command] == .off)
    #expect(row.modifiers.isEmpty)
  }

  @Test("Spotlight lets a ⌘ held once go with it")
  func spotlightUsesOnce() throws {
    var row = KeyRowPresses()
    _ = tap(&row, .command)
    #expect(
      try tap(&row, .spotlight, at: .seconds(1)) == [
        key(49, true, .command), key(49, false, .command), key(55, false),
      ]
    )
    #expect(row.shown.latches[.command] == .off)
  }

  @Test("a hardware modifier makes a finger on the row's a hold, and goes on with Switch Apps")
  func hardwareModifierHolds() throws {
    var row = KeyRowPresses()
    _ = row.press(.switchApps, at: .zero, held: [])
    _ = row.press(.option, at: .seconds(1), held: [])
    row.holdTouches()
    #expect(row.isSwitching)
    #expect(try row.lift(.option, at: .seconds(1) + .milliseconds(100), held: []) == [key(58, false, .command)])
    #expect(row.shown.latches[.option] == .off)
  }

  @Test("a let go clears every latch and Switch Apps")
  func letGo() {
    var row = KeyRowPresses()
    _ = tap(&row, .control)
    _ = tap(&row, .switchApps)
    row.letGo()
    #expect(row.modifiers.isEmpty)
    #expect(row.shown.latches.values.allSatisfy { $0 == .off })
    #expect(!row.isSwitching)
  }

  @Test("the row's modifiers go down and come up in the order control, option, command, shift, by their left keys")
  func rowModifierOrder() throws {
    var row = KeyRowPresses()
    for modifier in [KeyRowKey.shift, .command, .option, .control] {
      row.landed(modifier, at: .zero)
    }
    let all: Modifiers = [.control, .option, .command, .shift]
    #expect(
      try row.press(.escape, at: .seconds(1), held: []) == [
        key(KeyCode.leftControl, true, all), key(KeyCode.leftOption, true, all), key(KeyCode.leftCommand, true, all),
        key(KeyCode.leftShift, true, all), key(KeyCode.escape, true, all),
      ]
    )
    #expect(
      try row.release(held: []) == [
        key(KeyCode.escape, false, all), key(KeyCode.leftControl, false, [.option, .command, .shift]),
        key(KeyCode.leftOption, false, [.command, .shift]), key(KeyCode.leftCommand, false, .shift),
        key(KeyCode.leftShift, false),
      ]
    )
  }

  @Test("on the row command right, control D and home go once while held, and delete repeats")
  func rowTable() throws {
    #expect(!KeyRowPresses.repeats(try key(KeyCode.right, true, .command)))
    #expect(!KeyRowPresses.repeats(try key(KeyCode.d, true, .control)))
    #expect(!KeyRowPresses.repeats(try key(KeyCode.d, true)))
    #expect(!KeyRowPresses.repeats(try key(KeyCode.home, true)))
    #expect(KeyRowPresses.repeats(try key(KeyCode.delete, true)))
    #expect(KeyRowPresses.repeats(try key(KeyCode.delete, true, [.control, .option, .shift])))
    #expect(!KeyRowPresses.repeats(try key(KeyCode.delete, true, .command)))
  }

  @Test("the keys the row repeats are the keys its faces say repeat, each by its code")
  func rowRepeatsMatchFaces() throws {
    let keys: [KeyRowKey] = [
      .escape, .tab, .space, .returnKey, .delete, .left, .right, .up, .down, .forwardDelete, .home, .end, .pageUp,
      .pageDown,
    ]
    let numbers = 1...19
    for rowKey in keys + numbers.map(KeyRowKey.function) {
      let code = try #require(KeyRowPresses.code(rowKey))
      #expect(KeyRowPresses.repeats(try key(code, true)) == rowKey.repeats)
    }
  }
}
