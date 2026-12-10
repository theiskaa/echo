import CoreGraphics
import EchoLink
import EchoWire
import Testing

@testable import EchoHost

struct InputEventsTests {
  private let point = CGPoint(x: 100, y: 200)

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
    var units = [UniChar](repeating: 0, count: InputEvents.textPiece)
    var length = 0
    events[2].keyboardGetUnicodeString(maxStringLength: units.count, actualStringLength: &length, unicodeString: &units)
    #expect(String(utf16CodeUnits: units, count: length) == family + "b")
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

  @Test("a system action's shortcut goes down then up at once, each with exactly its modifiers, tagged")
  func shortcut() throws {
    let lookUp = SystemShortcut(code: 2, modifiers: [.control, .command])
    let events = InputEvents.shortcut(lookUp, source: try source())
    #expect(events.map(\.type) == [.keyDown, .keyUp])
    #expect(events.allSatisfy { $0.getIntegerValueField(.keyboardEventKeycode) == 2 })
    let all = InputEvents.flags([.shift, .control, .option, .command, .capsLock, .function])
    #expect(events.allSatisfy { $0.flags.intersection(all) == [.maskControl, .maskCommand] })
    #expect(events.allSatisfy { $0.getIntegerValueField(.eventSourceUserData) == InputTag.value })
  }

  @Test("a key goes with exactly its modifiers, marked as a repeat when held, and every event is tagged")
  func key() throws {
    let key = try #require(Key(code: 123, down: true, modifiers: .shift))
    let event = try #require(InputEvents.key(key, repeating: true, source: try source()))
    #expect(event.flags.intersection([.maskShift, .maskSecondaryFn, .maskCommand]) == .maskShift)
    #expect(event.getIntegerValueField(.keyboardEventAutorepeat) == 1)
    #expect(event.getIntegerValueField(.eventSourceUserData) == InputTag.value)
  }
}
