import EchoWire
import Foundation
import Testing

// A timed input message's body: its fields, then its send time.
private func timed(_ fields: [UInt8]) -> Data {
  Data(fields + [UInt8](repeating: 0, count: 8))
}

// A timed input message's body that lands at a place: its fields, its send time, then the place it was aimed at.
private func aimed(_ fields: [UInt8]) -> Data {
  timed(fields) + Data(repeating: 0, count: 4)
}

struct InputMessageTests {
  @Test("a kind the input lane doesn't carry is refused, as no reader of the input lane skips one")
  func unknownKind() {
    #expect(throws: WireError.unknownKind(200)) {
      try InputMessage.decode(kind: 200, body: Data())
    }
  }

  @Test(
    "a modifier, button, click count, scroll phase, momentum or system action this version doesn't define is refused",
    arguments: [
      (UInt8(2), timed([0x31, 0, 1, 64])),
      (UInt8(3), aimed([0, 0, 0, 0, 8])),
      (UInt8(4), aimed([32, 1, 1, 0, 0, 0, 0])),
      (UInt8(4), aimed([0, 1, 0, 0, 0, 0, 0])),
      (UInt8(5), aimed([0, 0, 0, 0, 0, 0, 0, 0, 0, 6, 0])),
      (UInt8(5), aimed([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 4])),
      (UInt8(9), timed([0])),
      (UInt8(9), timed([9])),
      (UInt8(10), Data([0, 0, 0, 0]) + timed([9, 0, 1, 64])),
      (UInt8(10), Data([0, 0, 0, 0]) + timed([9, 0, 0, 8])),
      (UInt8(10), Data([0, 0, 0, 0]) + timed([9, 0, 1, 1])),
    ]
  )
  func undefinedValue(kind: UInt8, body: Data) {
    #expect(throws: WireError.unknownValue) {
      try InputMessage.decode(kind: kind, body: body)
    }
  }

  @Test("a paste goes only with a key going down with ⌘, made or read")
  func pasteKey() throws {
    let text = try #require(ClipboardText("a"))
    #expect(PastedText(text, key: try #require(Key(code: 9, down: true, modifiers: [.command, .shift]))) != nil)
    #expect(PastedText(text, key: try #require(Key(code: 9, down: false, modifiers: .command))) == nil)
    #expect(PastedText(text, key: try #require(Key(code: 9, down: true, modifiers: .control))) == nil)
  }

  @Test("a press, a shortcut, ⌥Space, a paste or a system action may move the focus; typing, a release or a move never")
  func mayMoveFocus() throws {
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    let text = try #require(ClipboardText("a"))
    let moving: [InputMessage] = [
      .click(try #require(Click(button: 0, down: true, count: 1, x: 1, y: 2))),
      .key(paste),
      .key(try #require(Key(code: 9, down: true, modifiers: [.control, .shift]))),
      .key(try #require(Key(code: 49, down: true, modifiers: .option))),
      .paste(try #require(PastedText(text, key: paste))),
      .systemAction(SystemActionRequest(.missionControl)),
    ]
    #expect(moving.allSatisfy { $0.mayMoveFocus(holding: []) })
    let typed = InputMessage.text(try #require(TypedText("a")))
    let space = InputMessage.text(try #require(TypedText(" ")))
    #expect(typed.mayMoveFocus(holding: .command))
    #expect(space.mayMoveFocus(holding: .option))
    #expect(!typed.mayMoveFocus(holding: .option))
    let still: [InputMessage] = [
      .click(try #require(Click(button: 0, down: false, count: 1, x: 1, y: 2))),
      .key(try #require(Key(code: 9, down: false, modifiers: .command))),
      .key(try #require(Key(code: 9, down: true, modifiers: [.shift, .option]))),
      .key(try #require(Key(code: 49, down: true, modifiers: .shift))),
      typed,
      space,
      .pointer(try #require(Pointer(x: 1, y: 2, buttons: .left))),
      .scroll(Scroll(dx: 0, dy: 1, lines: true, phase: .none, momentum: .none)),
      .letGo(LetGo()),
    ]
    #expect(!still.contains { $0.mayMoveFocus(holding: .shift) })
  }

  @Test("modifiers, buttons or click counts this version doesn't define can't be sent")
  func undefinedOut() {
    #expect(Key(code: 0, down: true, modifiers: Modifiers(rawValue: 64)) == nil)
    #expect(Pointer(x: 0, y: 0, buttons: PointerButtons(rawValue: 8)) == nil)
    #expect(Click(button: 32, down: true, count: 1, x: 0, y: 0) == nil)
    #expect(Click(button: 0, down: true, count: 0, x: 0, y: 0) == nil)
  }

  @Test("a scroll's signed deltas read back with their signs")
  func signed() throws {
    let scroll = Scroll(dx: -1, dy: Int32.min, lines: true, phase: .none, momentum: .none)
    let bytes = InputMessage.scroll(scroll)
      .encoded()
    #expect(try InputMessage.decode(kind: bytes[4], body: bytes.dropFirst(5)) == .scroll(scroll))
  }

  @Test("a move, a click or a scroll carries the place of the picture it was aimed at, and reads back with it")
  func placed() throws {
    let aimed: [InputMessage] = [
      .pointer(try #require(Pointer(x: 1, y: 2, buttons: .left))),
      .click(try #require(Click(button: 0, down: true, count: 1, x: 1, y: 2))),
      .scroll(Scroll(dx: 0, dy: 1, lines: true, phase: .none, momentum: .none)),
    ]
    for message in aimed {
      let placed = message.placed(7)
      #expect(placed.place == 7)
      let bytes = placed.encoded()
      #expect(try InputMessage.decode(kind: bytes[4], body: bytes.dropFirst(5)) == placed)
    }
    let key = InputMessage.key(try #require(Key(code: 0x31, down: true, modifiers: [])))
    #expect(key.placed(7) == key)
    #expect(key.place == nil)
  }

  @Test(
    "keys, moves, clicks, scrolls, pastes, typed text and system actions carry the time they were stamped with; others none"
  )
  func stamped() throws {
    let key = InputMessage.key(try #require(Key(code: 0x31, down: true, modifiers: [])))
    let pasteKey = try #require(Key(code: 9, down: true, modifiers: .command))
    let pasted = try #require(ClipboardText("a"))
    let paste = InputMessage.paste(try #require(PastedText(pasted, key: pasteKey)))
    let scroll = InputMessage.scroll(Scroll(dx: 0, dy: 1, lines: true, phase: .none, momentum: .none))
    let text = InputMessage.text(try #require(TypedText("a")))
    let action = InputMessage.systemAction(SystemActionRequest(.lookUp))
    let letGo = InputMessage.letGo(LetGo())
    #expect(key.stamped(42).sent == 42)
    #expect(paste.stamped(42).sent == 42)
    #expect(scroll.stamped(42).sent == 42)
    #expect(text.stamped(42).sent == 42)
    #expect(action.stamped(42).sent == 42)
    #expect(letGo.stamped(42) == letGo)
    #expect(letGo.sent == nil)
  }

  @Test("only a key or a button going up, or a scroll or its coasting ending, lets go of something")
  func releases() throws {
    #expect(InputMessage.key(try #require(Key(code: 0x31, down: false, modifiers: []))).releases)
    #expect(InputMessage.click(try #require(Click(button: 0, down: false, count: 1, x: 0, y: 0))).releases)
    #expect(InputMessage.scroll(Scroll(dx: 0, dy: 0, lines: false, phase: .ended, momentum: .none)).releases)
    #expect(InputMessage.scroll(Scroll(dx: 0, dy: 0, lines: false, phase: .cancelled, momentum: .none)).releases)
    #expect(InputMessage.scroll(Scroll(dx: 0, dy: 0, lines: false, phase: .none, momentum: .ended)).releases)
    #expect(!InputMessage.scroll(Scroll(dx: 0, dy: 1, lines: false, phase: .changed, momentum: .none)).releases)
    #expect(!InputMessage.key(try #require(Key(code: 0x31, down: true, modifiers: []))).releases)
    #expect(!InputMessage.pointer(try #require(Pointer(x: 0, y: 0, buttons: .left))).releases)
    #expect(!InputMessage.text(try #require(TypedText("a"))).releases)
    let pasteKey = try #require(Key(code: 9, down: true, modifiers: .command))
    let copied = try #require(ClipboardText("a"))
    let pasted = try #require(PastedText(copied, key: pasteKey))
    #expect(!InputMessage.paste(pasted).releases)
    #expect(!InputMessage.systemAction(SystemActionRequest(.missionControl)).releases)
  }

  @Test("every system action reads back as itself, asked for and refused")
  func systemActions() throws {
    for action in SystemAction.allCases {
      let asked = InputMessage.systemAction(SystemActionRequest(action))
        .stamped(7)
      let bytes = asked.encoded()
      #expect(try InputMessage.decode(kind: bytes[4], body: bytes.dropFirst(Framing.headerSize)) == asked)
      let refused = ControlMessage.actionOff(ActionOff(action))
      let refusal = refused.encoded()
      #expect(try ControlMessage.decode(kind: refusal[4], body: refusal.dropFirst(Framing.headerSize)) == refused)
    }
  }

  @Test("typed text and a password show in no description or dump of their message, so no log holds them")
  func typedTextNeverShown() throws {
    let messages = [
      InputMessage.text(try #require(TypedText("hunter2"))), InputMessage.unlock(try #require(UnlockText("hunter2"))),
    ]
    for message in messages {
      var dumped = ""
      dump(message, to: &dumped)
      for words in [String(describing: message), String(reflecting: message), dumped] {
        #expect(!words.contains("hunter2"))
      }
    }
  }

  @Test("typed text holds 1 to 4,096 bytes and no control, made or read; joiners and direction marks are kept")
  func typedText() {
    #expect(TypedText("👨‍👩‍👧 \u{200F}שלום") != nil)
    #expect(TypedText(String(repeating: "a", count: TypedText.longest)) != nil)
    for text in ["", "a\nb", "a\tb", "\u{7F}", "\u{85}", String(repeating: "a", count: TypedText.longest + 1)] {
      #expect(TypedText(text) == nil)
    }
    // Read: no bytes, a line feed, bytes that aren't UTF-8, then a length over 4,096.
    let refused: [(Data, WireError)] = [
      (timed([0, 0]), .unknownValue),
      (timed([1, 0, 0x0A]), .notText),
      (timed([1, 0, 0xFF]), .notText),
      (timed([0x01, 0x10]), .tooLong(TypedText.longest + 1)),
    ]
    for (body, error) in refused {
      #expect(throws: error) {
        try InputMessage.decode(kind: 8, body: body)
      }
    }
  }
}
