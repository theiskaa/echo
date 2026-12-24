import AppKit
import EchoFront
import EchoFrontTestSupport
import EchoHost
import Testing

@testable import EchoMac

@MainActor
struct PictureViewDragTests {
  private let pasteboard = NSPasteboard(name: NSPasteboard.Name("dev.theiskaa.echo.tests.\(UUID())"))

  @Test(
    "a drag this Mac's own mouse doesn't hold is never taken by the picture, so a viewer of this Mac sends nothing on to a third Mac"
  )
  func viewersDrag() {
    defer { pasteboard.releaseGlobally() }
    var dropped = 0
    var holds = false
    var events = PaneEvents.none
    events.dragging = { $0 }
    events.dropped = { _, _, _ in dropped += 1 }
    let picture = PictureView(events: events, shortcut: { .standard }, window: { nil })
    picture.frame = NSRect(x: 0, y: 0, width: 100, height: 100)
    picture.shape = CGSize(width: 100, height: 100)
    let input = PaneInput(
      picture: picture,
      preferences: Preferences(PreferenceStore.inMemory()),
      window: { nil },
      onToggle: {},
      controlChanged: {},
      catchesKeys: { false },
      heldFlags: { _ in [] },
      holdsButton: { holds }
    )
    input.person.viewed(by: HostState.usingKey)
    let viewers = HeldDrag(1, at: NSPoint(x: 50, y: 50), carrying: pasteboard)
    #expect(picture.draggingEntered(viewers).isEmpty)
    #expect(picture.draggingUpdated(viewers).isEmpty)
    #expect(!picture.performDragOperation(viewers))
    #expect(dropped == 0)
    holds = true
    let own = HeldDrag(2, at: NSPoint(x: 50, y: 50), carrying: pasteboard)
    #expect(picture.draggingEntered(own) == .copy)
    // Up by the time it drops.
    holds = false
    #expect(picture.performDragOperation(own))
    #expect(dropped == 1)
  }
}
