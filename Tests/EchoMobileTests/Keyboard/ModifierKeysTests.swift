import EchoFront
import EchoWire
import Testing

@testable import EchoMobile

struct ModifierKeysTests {
  // `UIKeyModifierFlags`' bits, as UIKit gives them: Caps Lock, Shift, Control, Option, Command, the number pad.
  private let capsLock = 1 << 16
  private let shift = 1 << 17
  private let control = 1 << 18
  private let option = 1 << 19
  private let command = 1 << 20
  private let numericPad = 1 << 21

  @Test("Caps Lock, Shift, Control, Option and Command map to the wire's modifiers")
  func flags() {
    #expect(ModifierKeys.modifiers(capsLock) == .capsLock)
    #expect(ModifierKeys.modifiers(shift) == .shift)
    #expect(ModifierKeys.modifiers(control) == .control)
    #expect(ModifierKeys.modifiers(option) == .option)
    #expect(ModifierKeys.modifiers(command) == .command)
    #expect(ModifierKeys.modifiers(shift | option | command) == [.shift, .option, .command])
    #expect(ModifierKeys.modifiers(0) == [])
  }

  @Test("the number pad flag is dropped, and no flag gives Fn")
  func numberPadDropped() {
    #expect(ModifierKeys.modifiers(numericPad) == [])
    #expect(ModifierKeys.modifiers(numericPad | command) == .command)
    let every = ModifierKeys.modifiers(Int.max)
    #expect(!every.contains(.function))
  }

  @Test("a modifier key's up goes without its modifier, though UIKit still says it is held, unless the other side is")
  func upLetsGo() {
    var keys = ModifierKeys()
    #expect(keys.note(KeyCode.leftCommand, down: true, flags: .command) == .command)
    #expect(keys.note(KeyCode.rightCommand, down: true, flags: .command) == .command)
    #expect(keys.note(KeyCode.leftCommand, down: false, flags: .command) == .command)
    #expect(keys.note(KeyCode.rightCommand, down: false, flags: .command) == [])
    #expect(keys.note(KeyCode.leftShift, down: true, flags: [.shift, .capsLock]) == [.shift, .capsLock])
    #expect(keys.note(KeyCode.leftShift, down: false, flags: [.shift, .capsLock]) == .capsLock)
  }

  @Test("any other key goes with the modifiers UIKit gives it")
  func otherKeysKeepFlags() {
    var keys = ModifierKeys()
    _ = keys.note(KeyCode.leftShift, down: true, flags: .shift)
    #expect(keys.note(0, down: true, flags: [.shift, .command]) == [.shift, .command])
    #expect(keys.note(0, down: false, flags: []) == [])
    #expect(keys.modifiers == .shift)
  }

  @Test("the modifier keys held go down by their own sides as control begins, and Caps Lock never does")
  func downsBySide() {
    var keys = ModifierKeys()
    _ = keys.note(KeyCode.rightOption, down: true, flags: .option)
    _ = keys.note(KeyCode.leftShift, down: true, flags: [.option, .shift])
    _ = keys.note(KeyCode.capsLock, down: true, flags: [.option, .shift, .capsLock])
    let downs = keys.downs
    #expect(downs.map(\.code) == [KeyCode.leftShift, KeyCode.rightOption])
    #expect(downs.allSatisfy { $0.down && $0.modifiers == [.option, .shift] })
  }

  @Test("each side of every pair holds its own modifier, and Caps Lock and Fn hold none")
  func everySide() {
    let sides: [(code: UInt16, modifier: Modifiers)] = [
      (KeyCode.leftShift, .shift), (KeyCode.rightShift, .shift), (KeyCode.leftControl, .control),
      (KeyCode.rightControl, .control), (KeyCode.leftOption, .option), (KeyCode.rightOption, .option),
      (KeyCode.leftCommand, .command), (KeyCode.rightCommand, .command),
    ]
    for side in sides {
      var keys = ModifierKeys()
      #expect(keys.note(side.code, down: true, flags: []) == side.modifier)
      #expect(keys.modifiers == side.modifier)
      #expect(keys.downs.map(\.code) == [side.code])
      #expect(keys.note(side.code, down: false, flags: side.modifier) == [])
    }
    var keys = ModifierKeys()
    #expect(keys.note(KeyCode.capsLock, down: true, flags: []) == [])
    #expect(keys.note(KeyCode.function, down: true, flags: .function) == .function)
    #expect(keys.modifiers == [])
    #expect(keys.downs.isEmpty)
  }
}
