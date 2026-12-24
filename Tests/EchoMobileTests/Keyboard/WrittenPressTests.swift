import EchoFront
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

struct WrittenPressTests {
  // `UIKeyModifierFlags`' bits, as UIKit gives them.
  private let capsLock = 1 << 16
  private let shift = 1 << 17
  private let control = 1 << 18
  private let option = 1 << 19
  private let command = 1 << 20

  @Test("a key writes its own characters, however pressed a Return a line break and a Delete one, and ⌦ nothing")
  func writes() {
    let presses: [(press: KeyPress, writing: WrittenPress.Writing, isPlain: Bool)] = [
      (.test(0x04, 0, "a"), .text("a"), true),
      (.test(0x04, shift, "A"), .text("A"), true),
      (.test(0x04, option, "å"), .text("å"), true),
      (.test(0x2C, 0, " "), .text(" "), true),
      (.test(0x28, 0, "\r"), .text("\n"), true),
      (.test(0x28, capsLock, "\r"), .text("\n"), true),
      (.test(0x28, shift, "\r"), .text("\n"), false),
      (.test(0x28, option, "\r"), .text("\n"), false),
      (.test(0x58, 0, "\u{3}"), .text("\n"), false),
      (.test(0x2B, 0, "\t"), .text("\t"), true),
      (.test(0x2A, 0, "\u{8}"), .delete, true),
      (.test(0x2A, option, "\u{8}"), .delete, false),
      (.test(0x4C, 0, "UIKeyInputDelete"), .nothing, false),
      (.test(0x34, option, ""), .nothing, false),
    ]
    for (press, writing, isPlain) in presses {
      let written = WrittenPress(press, shortcut: .standard)
      #expect(written?.writing == writing)
      #expect(written?.isPlain == isPlain)
    }
  }

  @Test("a shortcut, ⌥Space, a modifier, a Tab with one and a key that moves are only the Mac's")
  func onlyTheMacs() {
    let presses: [KeyPress] = [
      .test(0x04, command, "a"),
      .test(0x04, control, "a"),
      .test(0x28, command, "\r"),
      .test(0x2C, option, "\u{a0}"),
      .test(0x50, 0, "UIKeyInputLeftArrow"),
      .test(0x29, 0, MobileKeyCharacters.escape),
      .test(0x2B, shift, "\t"),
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

  @Test("the row's keys write as a keyboard's do, and one of the person's shortcuts as the keys it holds")
  func rowKeys() {
    let own: [(modifiers: Modifiers, key: KeyRowKey, writing: WrittenPress.Writing?)] = [
      ([], .character("/"), .text("/")),
      (.shift, .character("/"), .nothing),
      (.shift, .returnKey, .text("\n")),
      (.option, .delete, .delete),
      ([], .tab, .text("\t")),
      (.shift, .tab, nil),
      (.option, .space, nil),
      (.command, .character("a"), nil),
      (.option, .left, nil),
    ]
    for (modifiers, key, writing) in own {
      let shortcut = RowShortcut(id: "s", name: "", modifiers: modifiers, key: key)
      #expect(WrittenPress(.shortcut("s"), shortcuts: [shortcut])?.writing == writing)
    }
    let keys: [(KeyRowKey, WrittenPress.Writing?)] = [
      (.returnKey, .text("\n")), (.tab, .text("\t")), (.space, .text(" ")), (.delete, .delete),
      (.forwardDelete, .nothing), (.escape, nil), (.left, nil), (.shift, nil), (.paste, nil),
    ]
    for (key, writing) in keys {
      #expect(WrittenPress(key, shortcuts: [])?.writing == writing)
    }
  }
}
