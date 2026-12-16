import Carbon.HIToolbox
import CoreGraphics
import EchoLink
import EchoWire
import Testing

@testable import EchoHost

struct InputEventsTests {
  private let point = CGPoint(x: 100, y: 200)
  // Every modifier's flag, so macOS's own other flags are left out of what is compared.
  private let all = InputEvents.flags([.shift, .control, .option, .command, .capsLock, .function])
  // What a keyboard's arrow carries as it is pressed, beside the modifiers held.
  private let arrow: CGEventFlags = [.maskSecondaryFn, .maskNumericPad]
  private static let arrows = [kVK_LeftArrow, kVK_RightArrow, kVK_DownArrow, kVK_UpArrow].map { UInt16($0) }

  private func source() throws -> CGEventSource {
    try #require(CGEventSource(stateID: .privateState))
  }

  @Test(
    "typed text goes as key downs and ups with no modifier, tagged, 20 UTF-16 units at most, cut between characters"
  )
  func text() throws {
    let family = "👨‍👩‍👧‍👦"
    let text = String(repeating: "a", count: 15) + family + "b"
    #expect(InputEvents.pieces(of: text) == [Substring(String(repeating: "a", count: 15)), Substring(family + "b")])
    let accented = InputEvents.pieces(of: "a" + String(repeating: "e\u{301}", count: 15))
    #expect(accented.map(\.utf16.count) == [19, 12])
    let events = InputEvents.text(text, source: try source())
    #expect(events.map { $0.type } == [.keyDown, .keyUp, .keyDown, .keyUp])
    #expect(typed(events[2]) == family + "b")
    #expect(events.allSatisfy { $0.flags.isDisjoint(with: InputEvents.flags([.shift, .control, .option, .command])) })
    #expect(events.allSatisfy { $0.getIntegerValueField(.eventSourceUserData) == InputTag.value })
  }

  @Test("a trackpad scroll goes in points, with its line fields a tenth of them, as macOS's own trackpad sends")
  func trackpadScroll() throws {
    var remainder = (x: 0.0, y: 0.0)
    let scroll = Scroll(dx: 0, dy: 2_600, lines: false, phase: .changed, momentum: .none)
    let event = try #require(
      InputEvents.scroll(scroll, at: point, modifiers: [], remainder: &remainder, source: try source())
    )
    #expect(event.getIntegerValueField(.scrollWheelEventPointDeltaAxis1) == 26)
    #expect(abs(event.getDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1) - 2.6) < 0.001)
    #expect(event.getIntegerValueField(.scrollWheelEventIsContinuous) == 1)
    #expect(event.getIntegerValueField(.scrollWheelEventScrollPhase) == 2)
  }

  @Test("coasting after a flick stays a trackpad scroll, not lines")
  func momentum() throws {
    var remainder = (x: 0.0, y: 0.0)
    let scroll = Scroll(dx: 0, dy: 500, lines: false, phase: .none, momentum: .changed)
    let event = try #require(
      InputEvents.scroll(scroll, at: point, modifiers: [], remainder: &remainder, source: try source())
    )
    #expect(event.getIntegerValueField(.scrollWheelEventIsContinuous) == 1)
    #expect(event.getIntegerValueField(.scrollWheelEventMomentumPhase) == 2)
  }

  @Test("fractions of a point are carried to the next scroll, so slow scrolling isn't rounded away")
  func remainder() throws {
    var remainder = (x: 0.0, y: 0.0)
    let small = Scroll(dx: 0, dy: 40, lines: false, phase: .changed, momentum: .none)
    let first = try #require(
      InputEvents.scroll(small, at: point, modifiers: [], remainder: &remainder, source: try source())
    )
    let second = try #require(
      InputEvents.scroll(small, at: point, modifiers: [], remainder: &remainder, source: try source())
    )
    let third = try #require(
      InputEvents.scroll(small, at: point, modifiers: [], remainder: &remainder, source: try source())
    )
    #expect(first.getIntegerValueField(.scrollWheelEventPointDeltaAxis1) == 0)
    #expect(second.getIntegerValueField(.scrollWheelEventPointDeltaAxis1) == 0)
    #expect(third.getIntegerValueField(.scrollWheelEventPointDeltaAxis1) == 1)
  }

  @Test("three steps of 0.4 point move 1.2 points in the whole fields and the fixed-point fields alike, never twice")
  func fractionsCountOnce() throws {
    var remainder = (x: 0.0, y: 0.0)
    let small = Scroll(dx: 40, dy: 40, lines: false, phase: .changed, momentum: .none)
    var whole = (x: Int64.zero, y: Int64.zero)
    var fixed = (x: 0.0, y: 0.0)
    for _ in 1...3 {
      let event = try #require(
        InputEvents.scroll(small, at: point, modifiers: [], remainder: &remainder, source: try source())
      )
      whole.y += event.getIntegerValueField(.scrollWheelEventPointDeltaAxis1)
      whole.x += event.getIntegerValueField(.scrollWheelEventPointDeltaAxis2)
      fixed.y += event.getDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1)
      fixed.x += event.getDoubleValueField(.scrollWheelEventFixedPtDeltaAxis2)
    }
    #expect(whole.y == 1)
    #expect(whole.x == 1)
    // Ten points to a line, as macOS's own trackpad sends them.
    #expect(abs(fixed.y - 0.12) < 0.001)
    #expect(abs(fixed.x - 0.12) < 0.001)
  }

  @Test("a mouse wheel notch goes as one line")
  func wheel() throws {
    var remainder = (x: 0.0, y: 0.0)
    let scroll = Scroll(dx: 0, dy: -100, lines: true, phase: .none, momentum: .none)
    let event = try #require(
      InputEvents.scroll(scroll, at: point, modifiers: [], remainder: &remainder, source: try source())
    )
    #expect(event.getIntegerValueField(.scrollWheelEventDeltaAxis1) == -1)
    #expect(event.getIntegerValueField(.scrollWheelEventIsContinuous) == 0)
  }

  @Test("a click carries the keys held, its own button number, and its click count")
  func click() throws {
    let middle = try #require(Click(button: 2, down: true, count: 2, x: 0, y: 0))
    let event = try #require(InputEvents.click(middle, at: point, modifiers: .command, source: try source()))
    #expect(event.type == .otherMouseDown)
    #expect(event.getIntegerValueField(.mouseEventButtonNumber) == 2)
    #expect(event.getIntegerValueField(.mouseEventClickState) == 2)
    #expect(event.flags.contains(.maskCommand))
    let back = try #require(Click(button: 3, down: true, count: 1, x: 0, y: 0))
    let backEvent = try #require(InputEvents.click(back, at: point, modifiers: [], source: try source()))
    #expect(backEvent.getIntegerValueField(.mouseEventButtonNumber) == 3)
  }

  @Test("a middle-button drag goes as the middle button")
  func middleDrag() throws {
    let event = try #require(InputEvents.move(to: point, buttons: .other, modifiers: [], source: try source()))
    #expect(event.type == .otherMouseDragged)
    #expect(event.getIntegerValueField(.mouseEventButtonNumber) == 2)
  }

  @Test("a side button's drag goes as the button held")
  func sideDrag() throws {
    let event = try #require(
      InputEvents.move(to: point, buttons: .other, other: 4, modifiers: [], source: try source())
    )
    #expect(event.type == .otherMouseDragged)
    #expect(event.getIntegerValueField(.mouseEventButtonNumber) == 4)
  }

  @Test("fn goes down and up as its own key around F11")
  func functionAroundF11() throws {
    let showDesktop = SystemShortcut(code: UInt16(kVK_F11), modifiers: .function)
    let events = InputEvents.shortcut(showDesktop, holding: [], source: try source())
    #expect(events.map(\.type) == [.flagsChanged, .keyDown, .keyUp, .flagsChanged])
    #expect(events.map { $0.getIntegerValueField(.keyboardEventKeycode) } == [63, 103, 103, 63])
    #expect(events.map { $0.flags.intersection(all) } == [.maskSecondaryFn, .maskSecondaryFn, .maskSecondaryFn, []])
    #expect(events.allSatisfy { $0.getIntegerValueField(.eventSourceUserData) == InputTag.value })
  }

  @Test("a system shortcut's events end with no modifier the viewer doesn't hold")
  func shortcutEndsAsHeld() throws {
    let lookUp = SystemShortcut(code: UInt16(kVK_ANSI_D), modifiers: [.control, .command])
    let events = InputEvents.shortcut(lookUp, holding: .shift, source: try source())
    #expect(events.map { $0.getIntegerValueField(.keyboardEventKeycode) } == [59, 55, 2, 2, 55, 59])
    let keys = events.filter { $0.type != .flagsChanged }
    #expect(keys.allSatisfy { $0.flags.intersection(all) == [.maskControl, .maskCommand] })
    #expect(events.last?.flags.intersection(all) == .maskShift)
  }

  @Test("a modifier the viewer holds stays down through a system shortcut that has it")
  func heldModifierStays() throws {
    let missionControl = SystemShortcut(code: UInt16(kVK_UpArrow), modifiers: .control)
    let events = InputEvents.shortcut(missionControl, holding: .control, source: try source())
    #expect(events.map(\.type) == [.keyDown, .keyUp])
    #expect(events.allSatisfy { $0.flags.contains(.maskControl) })
  }

  @Test("a system shortcut on an arrow presses it as a keyboard's arrow, and ends with only what the viewer holds")
  func arrowShortcut() throws {
    let missionControl = SystemShortcut(code: UInt16(kVK_UpArrow), modifiers: .control)
    let events = InputEvents.shortcut(missionControl, holding: .shift, source: try source())
    #expect(events.map(\.type) == [.flagsChanged, .keyDown, .keyUp, .flagsChanged])
    let own = events.map { $0.flags.intersection(arrow) }
    #expect(own == [[], arrow, [], []])
    let held = events.map { $0.flags.intersection(all.subtracting(arrow)) }
    #expect(held == [.maskControl, .maskControl, .maskControl, .maskShift])
  }

  @Test("a key goes with exactly its modifiers, marked as a repeat when held, and every event is tagged")
  func key() throws {
    let key = try #require(Key(code: UInt16(kVK_ANSI_A), down: true, modifiers: .shift))
    let event = try #require(InputEvents.key(key, repeating: true, source: try source()))
    #expect(event.flags.intersection(all.union(arrow)) == .maskShift)
    #expect(event.getIntegerValueField(.keyboardEventAutorepeat) == 1)
    #expect(event.getIntegerValueField(.eventSourceUserData) == InputTag.value)
  }

  @Test(
    "an arrow's press carries what a keyboard's arrow does beside its modifiers, and its release its modifiers alone",
    arguments: arrows,
    [Modifiers(), [.control], [.shift, .option]]
  )
  func arrowKey(code: UInt16, modifiers: Modifiers) throws {
    let held = InputEvents.flags(modifiers)
    let down = try #require(Key(code: code, down: true, modifiers: modifiers))
    let press = try #require(InputEvents.key(down, repeating: false, source: try source()))
    #expect(press.flags.intersection(all.union(arrow)) == held.union(arrow))
    let up = try #require(Key(code: code, down: false, modifiers: modifiers))
    let release = try #require(InputEvents.key(up, repeating: false, source: try source()))
    #expect(release.flags.intersection(all.union(arrow)) == held)
  }

  @Test("a held arrow's repeat carries what its press does")
  func arrowRepeat() throws {
    let down = try #require(Key(code: UInt16(kVK_DownArrow), down: true, modifiers: .shift))
    let event = try #require(InputEvents.key(down, repeating: true, source: try source()))
    #expect(event.flags.intersection(all.union(arrow)) == arrow.union(.maskShift))
    #expect(event.getIntegerValueField(.keyboardEventAutorepeat) == 1)
  }

  @Test(
    "no key but an arrow gains an arrow's flags, the keys numbered beside them neither",
    arguments: [kVK_ANSI_A, kVK_Return, kVK_F1, kVK_Home, kVK_PageDown, kVK_ANSI_Keypad5, 127].map { UInt16($0) }
  )
  func otherKeys(code: UInt16) throws {
    let down = try #require(Key(code: code, down: true, modifiers: .control))
    let event = try #require(InputEvents.key(down, repeating: false, source: try source()))
    #expect(event.flags.intersection(all.union(arrow)) == .maskControl)
  }

  // What a text event carries, as typed text.
  private func typed(_ event: CGEvent) -> String {
    var units = [UniChar](repeating: 0, count: InputEvents.textPiece)
    var length = 0
    event.keyboardGetUnicodeString(maxStringLength: units.count, actualStringLength: &length, unicodeString: &units)
    return String(decoding: units.prefix(length), as: UTF16.self)
  }

  @Test("one character with ⌘ held builds its key down and up with ⌘")
  func typedShortcut() throws {
    let events = InputEvents.typed("z", held: .command, table: try LayoutFixture.table("German"), source: try source())
    #expect(events.map(\.type) == [.keyDown, .keyUp])
    #expect(events.allSatisfy { $0.getIntegerValueField(.keyboardEventKeycode) == Int64(kVK_ANSI_Y) })
    #expect(events.allSatisfy { $0.flags.intersection(all) == .maskCommand })
    #expect(events.allSatisfy { $0.getIntegerValueField(.eventSourceUserData) == InputTag.value })
  }

  @Test("two characters with ⌘ held build text with no modifier")
  func typedLonger() throws {
    let events = InputEvents.typed("zq", held: .command, table: try LayoutFixture.table("US"), source: try source())
    #expect(events.map { $0.getIntegerValueField(.keyboardEventKeycode) } == [0, 0])
    #expect(events.map(typed) == ["zq", "zq"])
    #expect(events.allSatisfy { $0.flags.intersection(all).isEmpty })
  }

  @Test("a character no key types builds text")
  func typedUntyped() throws {
    let events = InputEvents.typed("👍🏽", held: .command, table: try LayoutFixture.table("US"), source: try source())
    #expect(events.map(typed) == ["👍🏽", "👍🏽"])
    #expect(events.allSatisfy { $0.flags.intersection(all).isEmpty })
  }

  @Test("a character that would make ⌃⌘Q, ⇧⌘Q or ⌥⇧⌘Q on this Mac's layout builds nothing, and Q's key is the layout's")
  func typedCutOff() throws {
    let source = try source()
    let us = try LayoutFixture.table("US")
    #expect(InputEvents.typed("q", held: [.control, .command], table: us, source: source).isEmpty)
    #expect(InputEvents.typed("Q", held: .command, table: us, source: source).isEmpty)
    #expect(InputEvents.typed("q", held: [.option, .shift, .command], table: us, source: source).isEmpty)
    #expect(
      InputEvents.typed("й", held: [.control, .command], table: try LayoutFixture.table("Russian"), source: source)
        .isEmpty
    )
    let french = try LayoutFixture.table("French")
    #expect(InputEvents.typed("q", held: [.control, .command], table: french, source: source).isEmpty)
    #expect(InputEvents.typed("a", held: [.shift, .command], table: french, source: source).count == 2)
  }

  @Test("on a US layout q builds nothing for exactly the three chords that cut off, with caps lock or without")
  func typedEveryChord() throws {
    let source = try source()
    let us = try LayoutFixture.table("US")
    let cutOffs: Set<UInt8> = [
      Modifiers([.control, .command]).rawValue, Modifiers([.shift, .command]).rawValue,
      Modifiers([.option, .shift, .command]).rawValue,
    ]
    for bits in 1..<16 {
      let chord = Modifiers(rawValue: UInt8(bits))
      for extra in [[], .capsLock] as [Modifiers] {
        let events = InputEvents.typed("q", held: chord.union(extra), table: us, source: source)
        #expect(events.isEmpty == cutOffs.contains(chord.rawValue))
      }
    }
    #expect(InputEvents.typed("Q", held: [.option, .command], table: us, source: source).isEmpty)
    #expect(InputEvents.typed("Q", held: [.control, .command], table: us, source: source).count == 2)
  }
}
