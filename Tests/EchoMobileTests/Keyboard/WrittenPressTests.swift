import EchoFront
import Testing

@testable import EchoMobile

struct WrittenPressTests {
  // `UIKeyModifierFlags`' bits, as UIKit gives them.
  private let capsLock = 1 << 16
  private let shift = 1 << 17
  private let control = 1 << 18
  private let option = 1 << 19
  private let command = 1 << 20

  @Test("a key writes its own characters, and Return, Tab and Delete pressed alone what the on-screen keyboard's do")
  func writes() {
    let presses: [(KeyPress, WrittenPress)] = [
      (.test(0x04, 0, "a"), .text("a")),
      (.test(0x04, shift, "A"), .text("A")),
      (.test(0x04, option, "å"), .text("å")),
      (.test(0x2C, 0, " "), .text(" ")),
      (.test(0x28, 0, "\r"), .text("\n")),
      (.test(0x28, capsLock, "\r"), .text("\n")),
      (.test(0x2B, 0, "\t"), .text("\t")),
      (.test(0x2A, 0, "\u{8}"), .delete),
    ]
    for (press, written) in presses {
      #expect(WrittenPress(press, shortcut: .standard) == written)
    }
  }

  @Test("a shortcut, ⌥Space, a key that types nothing to read, and Return, Tab or Delete with a modifier write nothing")
  func writesNothing() {
    let presses: [KeyPress] = [
      .test(0x04, command, "a"),
      .test(0x04, control, "a"),
      .test(0x2C, option, "\u{a0}"),
      .test(0x50, 0, "UIKeyInputLeftArrow"),
      .test(0x29, 0, MobileKeyCharacters.escape),
      .test(0x34, option, ""),
      .test(0x58, 0, "\u{3}"),
      .test(0x28, shift, "\r"),
      .test(0x2B, shift, "\t"),
      .test(0x2A, option, "\u{8}"),
      .test(0xE1, shift, ""),
    ]
    for press in presses {
      #expect(WrittenPress(press, shortcut: .standard) == nil)
    }
  }

  @Test("the control shortcut writes nothing, whatever its keys type")
  func shortcut() {
    let shortcut = ControlShortcut(keyCode: KeyCode.k, character: "k", modifiers: [.option])
    #expect(WrittenPress(.test(0x0E, option, "˚"), shortcut: shortcut) == nil)
  }
}
