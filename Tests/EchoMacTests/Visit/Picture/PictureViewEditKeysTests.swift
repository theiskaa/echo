import AppKit
import EchoFront
import EchoTestSupport
import Testing

@testable import EchoMac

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
