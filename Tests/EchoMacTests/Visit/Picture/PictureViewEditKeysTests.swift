import AppKit
import EchoFront
import EchoTestSupport
import Testing

@testable import EchoMac
@testable import EchoUI

@MainActor
struct PictureViewEditKeysTests {
  @Test("⌘Z, ⇧⌘Z and ⌘X at a picture only watched ask Control to bounce, as any key does, but not from a field")
  func watching() throws {
    var events = PaneEvents.none
    let bounces = Recorder<Void>()
    events.watchingInput = { bounces.record(()) }
    let window = NSWindow(contentRect: .zero, styleMask: .titled, backing: .buffered, defer: true)
    window.isReleasedWhenClosed = false
    let picture = PictureView(events: events, shortcut: { .standard }, window: { [weak window] in window })
    window.contentView = picture
    let (undo, cut) = try (Self.code("z"), Self.code("x"))
    let keys = try [
      NSEvent.stroke(undo, "z", flags: .command),
      NSEvent.stroke(undo, "Z", flags: [.shift, .command]),
      NSEvent.stroke(cut, "x", flags: .command),
      // ⌘X as a Russian layout types it.
      NSEvent.stroke(cut, "ч", flags: .command),
    ]
    window.makeFirstResponder(nil)
    #expect(keys.map(picture.performKeyEquivalent) == Array(repeating: false, count: keys.count))
    #expect(bounces.all.isEmpty)
    window.makeFirstResponder(picture)
    #expect(keys.map(picture.performKeyEquivalent) == Array(repeating: true, count: keys.count))
    #expect(bounces.all.count == keys.count)
  }

  @Test("a letter, its repeat and any button's click bounce Control only while watching: over a pause it is chosen")
  func bounces() throws {
    var events = PaneEvents.none
    let bounces = Recorder<Void>()
    events.watchingInput = { bounces.record(()) }
    let picture = PictureView(events: events, shortcut: { .standard }, window: { nil })
    let routing = PaneInput(
      picture: picture,
      preferences: Preferences(PreferenceStore.inMemory()),
      window: { nil },
      onToggle: {},
      controlChanged: {},
      heldFlags: { _ in [] }
    )
    let letters = try [NSEvent.stroke(0, "a"), NSEvent.stroke(0, "a", isARepeat: true)]
    let presses: [(NSEvent.EventType, (NSEvent) -> Void)] = [
      (.leftMouseDown, picture.mouseDown), (.rightMouseDown, picture.rightMouseDown),
      (.otherMouseDown, picture.otherMouseDown),
    ]
    let clicks = try presses.map { type, press in (try Self.press(type), press) }
    var watching = PreviewStates.controlling
    watching.mode = .watching
    let paused = PreviewStates.paused
    for (chrome, covered, count) in [(paused, false, 0), (paused, true, 0), (watching, false, 5)] {
      routing.route(chrome, covered: covered)
      letters.forEach(picture.keyDown)
      for (click, press) in clicks {
        press(click)
      }
      #expect(bounces.all.count == count)
    }
  }

  private static func press(_ type: NSEvent.EventType) throws -> NSEvent {
    try #require(
      NSEvent.mouseEvent(
        with: type,
        location: .zero,
        modifierFlags: [],
        timestamp: .zero,
        windowNumber: .zero,
        context: nil,
        eventNumber: .zero,
        clickCount: 1,
        pressure: 1
      )
    )
  }

  // The key that types `letter` on this Mac's layout: Z and X don't stand in one place on every keyboard.
  private static func code(_ letter: String) throws -> UInt16 {
    let codes = UInt16.zero..<KeyCode.escape
    let code = try codes.first { code in
      let typed = try NSEvent.stroke(code, letter)
        .characters(byApplyingModifiers: .command)
      return typed == letter
    }
    return try #require(code)
  }
}
