import EchoFront
import EchoWire
import Testing

@testable import EchoMobile

struct LinePressTests {
  // `UIKeyModifierFlags`' bits, as UIKit gives them.
  private let capsLock = 1 << 16
  private let shift = 1 << 17
  private let control = 1 << 18
  private let option = 1 << 19
  private let command = 1 << 20
  // HID usages, as `UIKey.keyCode` gives them.
  private let a = 0x04
  private let w = 0x1A
  private let left = 0x50
  private let returnKey = 0x28
  private let leftCommand = 0xE3
  private let grave = 0x35
  private let shortcut = ControlShortcut(keyCode: KeyCode.grave, character: "`", modifiers: [.control, .command])

  @Test("a key alone or with shift, option or caps lock writes the line, and with control it goes to the Mac")
  func plainKeysAndControl() {
    for flags in [0, shift, option, capsLock, shift | option | capsLock] {
      #expect(LinePress.edits(.test(a, flags), shortcut: shortcut))
    }
    #expect(!LinePress.edits(.test(a, control), shortcut: shortcut))
    #expect(!LinePress.edits(.test(left, control | shift), shortcut: shortcut))
  }

  @Test("command with an editing key stays with the line, command with any other key and a modifier alone go")
  func commandKeys() {
    #expect(LinePress.edits(.test(a, command), shortcut: shortcut))
    #expect(LinePress.edits(.test(left, command | shift), shortcut: shortcut))
    #expect(!LinePress.edits(.test(w, command), shortcut: shortcut))
    #expect(!LinePress.edits(.test(leftCommand, command), shortcut: shortcut))
    #expect(!LinePress.edits(.test(grave, control | command), shortcut: shortcut))
  }

  @Test("only command return inserts and returns, with caps lock too, never with another modifier")
  func commandReturn() {
    #expect(LinePress.insertsAndReturns(.test(returnKey, command), shortcut: shortcut))
    #expect(LinePress.insertsAndReturns(.test(returnKey, command | capsLock), shortcut: shortcut))
    #expect(!LinePress.insertsAndReturns(.test(returnKey, command | shift), shortcut: shortcut))
    #expect(!LinePress.insertsAndReturns(.test(returnKey, 0), shortcut: shortcut))
  }
}
