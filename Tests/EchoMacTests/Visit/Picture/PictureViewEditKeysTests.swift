import AppKit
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
    let keys = try [
      NSEvent.stroke(6, "z", flags: .command),
      NSEvent.stroke(6, "Z", flags: [.shift, .command]),
      NSEvent.stroke(7, "x", flags: .command),
    ]
    window.makeFirstResponder(nil)
    #expect(keys.map(picture.performKeyEquivalent) == [false, false, false])
    #expect(bounces.all.isEmpty)
    window.makeFirstResponder(picture)
    #expect(keys.map(picture.performKeyEquivalent) == [true, true, true])
    #expect(bounces.all.count == keys.count)
  }
}
