import AppKit
import Testing

@testable import EchoMac

/// The picture gliding at the edge of what shows says as it starts and stops, once each.
@MainActor
struct PictureGlideTests {
  @Test("a glide says it starts as the pointer comes near the edge, and it stops once, as the pointer leaves")
  func saysStartAndStop() {
    let window = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 400, height: 300),
      styleMask: .titled,
      backing: .buffered,
      defer: false
    )
    let scroller = NSScrollView(frame: NSRect(x: 0, y: 0, width: 400, height: 300))
    let view = NSView(frame: NSRect(x: 0, y: 0, width: 1600, height: 1200))
    scroller.documentView = view
    window.contentView = scroller
    var said: [Bool] = []
    let glide = PictureGlide(view: view) {
      true
    } moved: { _ in
    } gliding: {
      said.append($0)
    }
    let shown = view.visibleRect
    let edge = CGPoint(x: shown.maxX - 1, y: shown.midY)
    let middle = CGPoint(x: shown.midX, y: shown.midY)
    glide.follow(edge, inWindow: .zero)
    glide.follow(edge, inWindow: .zero)
    #expect(said == [true])
    glide.follow(middle, inWindow: .zero)
    glide.follow(middle, inWindow: .zero)
    glide.stop()
    #expect(said == [true, false])
  }
}
