import EchoFront
import EchoWire
import Testing

@testable import EchoMobile

struct ShortcutCatchTests {
  // A shortcut of two modifiers, as ⌃⌘` is, so a modifier let go first still leaves one held.
  private let shortcut = ControlShortcut(keyCode: KeyCode.grave, character: "`", modifiers: [.control, .command])
  private let chord: Modifiers = [.control, .command]

  @Test("the shortcut's press toggles once and its up is swallowed, also once its modifiers are let go first")
  func shortcutCaught() {
    var caught = ShortcutCatch()
    let pressed = caught.down(KeyCode.grave, modifiers: chord, shortcut: shortcut)
    let lifted = caught.up(KeyCode.grave, modifiers: [], shortcut: shortcut)
    let again = caught.up(KeyCode.grave, modifiers: [], shortcut: shortcut)
    #expect(pressed == .toggle)
    #expect(lifted == .swallow)
    #expect(again == .other)
  }

  @Test("a hardware keyboard going forgets its own presses, while a row's key down comes up as it went down")
  func keyboardGoneKeepsTheRow() {
    var caught = ShortcutCatch()
    #expect(caught.down(KeyCode.grave, from: .row, modifiers: [], shortcut: shortcut) == .other)
    caught.forget(.keyboard)
    #expect(caught.up(KeyCode.grave, from: .row, modifiers: chord, shortcut: shortcut) == .other)
  }

  @Test("a key let go after the shortcut's modifiers went down comes up as it went down")
  func lookalikeUpIsTheKeys() {
    var caught = ShortcutCatch()
    let pressed = caught.down(KeyCode.grave, modifiers: [], shortcut: shortcut)
    let lifted = caught.up(KeyCode.grave, modifiers: chord, shortcut: shortcut)
    #expect(pressed == .other)
    #expect(lifted == .other)
  }

  @Test("a fresh press of the shortcut's key alone is that key's own")
  func freshPressIsTheKeys() {
    var caught = ShortcutCatch()
    _ = caught.down(KeyCode.grave, modifiers: chord, shortcut: shortcut)
    let fresh = caught.down(KeyCode.grave, modifiers: [], shortcut: shortcut)
    let lifted = caught.up(KeyCode.grave, modifiers: [], shortcut: shortcut)
    #expect(fresh == .other)
    #expect(lifted == .other)
  }

  @Test("the up of a press never seen is swallowed when it is the shortcut, as when the menu took the press")
  func unseenShortcutUp() {
    var caught = ShortcutCatch()
    let shortcutUp = caught.up(KeyCode.grave, modifiers: chord, shortcut: shortcut)
    let otherUp = caught.up(KeyCode.c, modifiers: chord, shortcut: shortcut)
    #expect(shortcutUp == .swallow)
    #expect(otherUp == .other)
  }

  @Test("Take Control chosen by the shortcut's keys toggles once until the key comes up; with the pointer, every time")
  func menuOnceAPress() {
    var caught = ShortcutCatch()
    let first = caught.menu(held: chord, shortcut: shortcut)
    let repeated = caught.menu(held: chord, shortcut: shortcut)
    let lifted = caught.up(KeyCode.grave, modifiers: [], shortcut: shortcut)
    let next = caught.menu(held: chord, shortcut: shortcut)
    #expect(first)
    #expect(!repeated)
    #expect(lifted == .swallow)
    #expect(next)
    var clicked = ShortcutCatch()
    let click = clicked.menu(held: [], shortcut: shortcut)
    let secondClick = clicked.menu(held: [], shortcut: shortcut)
    #expect(click)
    #expect(secondClick)
  }

  @Test("once forgotten, an up of a press caught before goes as it would")
  func forgets() {
    var caught = ShortcutCatch()
    _ = caught.down(KeyCode.grave, modifiers: chord, shortcut: shortcut)
    caught.forget()
    let lifted = caught.up(KeyCode.grave, modifiers: [], shortcut: shortcut)
    #expect(lifted == .other)
  }

  @Test("a key down on the Mac from one keyboard is never the shortcut from the other, and each press gets its own up")
  func keyDownElsewhereIsTheKeys() {
    let delete = ControlShortcut(keyCode: KeyCode.delete, character: "\u{8}", modifiers: .option)
    var caught = ShortcutCatch()
    let hardware = caught.down(KeyCode.delete, from: .keyboard, modifiers: [], shortcut: delete)
    let row = caught.down(KeyCode.delete, from: .row, modifiers: .option, shortcut: delete)
    let rowUp = caught.up(KeyCode.delete, from: .row, modifiers: .option, shortcut: delete)
    let hardwareUp = caught.up(KeyCode.delete, from: .keyboard, modifiers: .option, shortcut: delete)
    #expect([hardware, row, rowUp, hardwareUp] == [.other, .other, .other, .other])
  }
}
