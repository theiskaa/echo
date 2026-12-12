import AppKit
import EchoFront
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoApp
@testable import EchoLink
@testable import EchoUI

@MainActor
struct PaneInputTests {
  private let pasteboard = NSPasteboard(name: NSPasteboard.Name("dev.theiskaa.echo.tests.\(UUID())"))

  @Test("a key the tap caught goes nowhere while control doesn't reach the other Mac")
  func caughtNotControlling() throws {
    let suite = try TestDefaults()
    let recorder = Recorder<InputMessage>()
    let preferences = Preferences(suite.defaults)
    let picture = PictureView(events: .none, shortcut: { preferences.controlShortcut }, window: { nil })
    let routing = PaneInput(
      picture: picture,
      preferences: preferences,
      window: { nil },
      onToggle: {},
      controlChanged: {}
    )
    routing.begin(VisitInput(clipboard: .live(Clipboard(pasteboard) { .ask })) { recorder.record($0) })
    let key = try #require(Key(code: KeyCode.c, down: true, modifiers: .command))
    routing.caught(key, isPaste: false)
    routing.caught(key, isPaste: true)
    #expect(!routing.controlling)
    #expect(recorder.all.isEmpty)
  }

  @Test("a key this Mac marked as a repeat never leaves the picture; the other Mac's pace makes the repeats")
  func ownRepeatStays() throws {
    let suite = try TestDefaults()
    let preferences = Preferences(suite.defaults)
    let picture = PictureView(events: .none, shortcut: { preferences.controlShortcut }, window: { nil })
    let keys = Recorder<Key>()
    picture.onKey = { key, _ in keys.record(key) }
    picture.isTakingInput = true
    for isARepeat in [false, true, true] {
      picture.keyDown(with: try deleteDown(isARepeat: isARepeat))
    }
    #expect(keys.all == [try #require(Key(code: KeyCode.delete, down: true, modifiers: []))])
  }

  @Test("a held key on a Mac viewer repeats at the other Mac's pace, and the window losing key stops it")
  func repeatsAtTheOtherMacsPace() async throws {
    let suite = try TestDefaults()
    let preferences = Preferences(suite.defaults)
    let clock = ManualClock()
    let window = KeyWindow()
    let picture = PictureView(events: .none, shortcut: { preferences.controlShortcut }, window: { window })
    let routing = PaneInput(
      picture: picture,
      preferences: preferences,
      window: { window },
      onToggle: {},
      controlChanged: {},
      clock: clock,
      catchesKeys: { false }
    )
    let recorder = Recorder<InputMessage>()
    routing.begin(VisitInput(clipboard: .live(Clipboard(pasteboard) { .ask })) { recorder.record($0) })
    routing.pace = try #require(KeyRepeatPace(delayMicroseconds: 225_000, intervalMicroseconds: 30_000))
    routing.route(PreviewStates.controlling, covered: false)
    try #require(routing.controlling)
    let delete = try #require(Key(code: KeyCode.delete, down: true, modifiers: []))
    let deletes = { recorder.all.filter { $0 == .key(delete) }.count }
    routing.caught(delete, isPaste: false)
    await eventually { clock.sleeping == 1 }
    clock.advance(by: .milliseconds(225))
    await eventually { deletes() == 2 }
    window.key = false
    routing.route()
    #expect(!routing.controlling)
    await eventually { clock.sleeping == 0 }
    clock.advance(by: .seconds(1))
    #expect(deletes() == 2)
    #expect(recorder.all.last == .letGo(LetGo()))
    routing.end()
  }

  private func deleteDown(isARepeat: Bool) throws -> NSEvent {
    try #require(
      NSEvent.keyEvent(
        with: .keyDown,
        location: .zero,
        modifierFlags: [],
        timestamp: 0,
        windowNumber: 0,
        context: nil,
        characters: "\u{7F}",
        charactersIgnoringModifiers: "\u{7F}",
        isARepeat: isARepeat,
        keyCode: KeyCode.delete
      )
    )
  }
}
