import AppKit
import EchoFront
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoHost
@testable import EchoMac
@testable import EchoUI

/// A scroll with ⌘ over the Mac's picture: watching, it zooms the picture about the pointer, as a browser does;
/// controlling, it is the other Mac's, ⌘ and all.
extension PicturePaneZoomTests {
  // The flags ⌘ held gives a scroll or its own key, with the left ⌘'s own bit.
  private static let command = NSEvent.ModifierFlags(rawValue: NSEvent.ModifierFlags.command.rawValue | 0x08)

  // A scroll `up` with ⌘ held at (300, 200) of the window, from its bottom left: a mouse wheel's lines with no phase,
  // or a trackpad's points with its gesture's `phase`.
  private static func scroll(up: Int32, lines: Bool, phase: CGScrollPhase? = nil) throws -> NSEvent {
    let units: CGScrollEventUnit = lines ? .line : .pixel
    let event = try #require(
      CGEvent(scrollWheelEvent2Source: nil, units: units, wheelCount: 1, wheel1: up, wheel2: 0, wheel3: 0)
    )
    event.flags = .maskCommand
    let screen = try #require(NSScreen.screens.first)
    event.location = CGPoint(x: 300, y: screen.frame.height - 200)
    if let phase {
      event.setIntegerValueField(.scrollWheelEventScrollPhase, value: Int64(phase.rawValue))
    }
    return try #require(NSEvent(cgEvent: event))
  }

  // Two notches of a wheel, or a trackpad's gesture going 100 points the same way: each zooms by a quarter.
  private static func quarterUp(lines: Bool) throws -> [NSEvent] {
    guard !lines else {
      return [try scroll(up: -2, lines: true)]
    }
    return [
      try scroll(up: 0, lines: false, phase: .began),
      try scroll(up: -60, lines: false, phase: .changed),
      try scroll(up: -40, lines: false, phase: .changed),
      try scroll(up: 0, lines: false, phase: .ended),
    ]
  }

  @Test(
    "⌘ and a scroll while watching zoom the picture about the pointer and send the other Mac nothing",
    arguments: [false, true]
  )
  func commandScrollZooms(lines: Bool) throws {
    let pane = pane()
    defer { pane.end() }
    let fit = try #require(pane.fitValue)
    let steps = try Self.quarterUp(lines: lines)
    let point = pane.roomPoint(of: steps[0])
    let room = CGRect(origin: .zero, size: pane.zoomRoom)
    #expect(room.contains(point))
    let before = share(under: point, in: pane)
    let sentBefore = sent.all.count
    for step in steps {
      pane.picture.scrollWheel(with: step)
    }
    let value = try #require(pane.zooms.laidOut)
    #expect(abs(value - fit * 1.25) < 0.001)
    let after = share(under: point, in: pane)
    #expect(abs(after.x - before.x) < 0.002)
    #expect(abs(after.y - before.y) < 0.002)
    #expect(sent.all.count == sentBefore)
  }

  @Test("⌘ and a scroll while controlling go to the other Mac as a scroll with ⌘ held, and zoom nothing here")
  func commandScrollGoesThere() throws {
    let window = KeyWindow()
    let pane = pane(in: window)
    defer { pane.end() }
    pane.apply(PreviewStates.controlling)
    try #require(pane.picture.isTakingInput)
    let from = sent.all.count
    let commandDown = try #require(
      NSEvent.keyEvent(
        with: .flagsChanged,
        location: .zero,
        modifierFlags: Self.command,
        timestamp: .zero,
        windowNumber: .zero,
        context: nil,
        characters: "",
        charactersIgnoringModifiers: "",
        isARepeat: false,
        keyCode: KeyCode.leftCommand
      )
    )
    pane.picture.flagsChanged(with: commandDown)
    let steps = try Self.quarterUp(lines: false) + Self.quarterUp(lines: true)
    for step in steps {
      pane.picture.scrollWheel(with: step)
    }
    let there = Array(sent.all.dropFirst(from))
    let held = try #require(Key(code: KeyCode.leftCommand, down: true, modifiers: .command))
    let after = there.dropFirst()
    #expect(there.first == .key(held))
    #expect(after.filter { if case .scroll = $0 { true } else { false } }.count == steps.count)
    #expect(!after.contains { if case .key = $0 { true } else { false } })
    #expect(pane.laysOutFit)
    #expect(pane.zooms.laidOut == nil)
  }
}
