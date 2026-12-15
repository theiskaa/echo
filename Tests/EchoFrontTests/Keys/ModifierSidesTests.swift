import EchoWire
import Testing

@testable import EchoFront

struct ModifierSidesTests {
  @Test("the left keys come in Apple's order, control, option, shift, command")
  func leftsInOrder() {
    #expect(ModifierSides.lefts.map(\.code) == [59, 58, 56, 55])
    #expect(ModifierSides.lefts.map(\.modifier) == [.control, .option, .shift, .command])
    #expect(ModifierSides.left(.shift) == KeyCode.leftShift)
    #expect(ModifierSides.left(.capsLock) == nil)
    #expect(ModifierSides.left([.shift, .command]) == nil)
  }

  @Test("both sides of a pair hold its modifier, and Caps Lock, Fn and other keys hold none")
  func sides() {
    #expect(ModifierSides.modifier(KeyCode.rightShift) == .shift)
    #expect(ModifierSides.modifier(KeyCode.rightControl) == .control)
    #expect(ModifierSides.modifier(KeyCode.rightOption) == .option)
    #expect(ModifierSides.modifier(KeyCode.rightCommand) == .command)
    #expect(ModifierSides.modifier(KeyCode.capsLock) == nil)
    #expect(ModifierSides.modifier(KeyCode.function) == nil)
    #expect(ModifierSides.modifier(KeyCode.tab) == nil)
    #expect(ModifierSides.sides.count == 8)
  }

  @Test("the keys down hold the modifiers of every side among them")
  func modifiersOfKeys() {
    let codes: [UInt16] = [KeyCode.rightCommand, KeyCode.leftOption, KeyCode.capsLock, KeyCode.tab]
    #expect(ModifierSides.modifiers(of: codes) == [.command, .option])
    #expect(ModifierSides.modifiers(of: [UInt16]()) == [])
  }
}
