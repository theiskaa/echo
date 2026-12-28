import AppKit
import Testing

@testable import EchoMac

@MainActor
struct PaneZoomMapTests {
  @Test("a click on the map that slips by a point is still a click, and three points make it a drag")
  func slip() throws {
    let map = PaneZoomMap()
    map.frame = CGRect(x: 0, y: 0, width: 100, height: 60)
    var told: [String] = []
    map.clicked = { told.append("clicked") }
    map.dragged = { _ in told.append("dragged") }
    map.lifted = { told.append("lifted") }
    map.mouseDown(with: try mouse(.leftMouseDown, x: 50))
    map.mouseDragged(with: try mouse(.leftMouseDragged, x: 51))
    map.mouseUp(with: try mouse(.leftMouseUp, x: 51))
    #expect(told == ["clicked"])
    told = []
    map.mouseDown(with: try mouse(.leftMouseDown, x: 50))
    map.mouseDragged(with: try mouse(.leftMouseDragged, x: 53))
    // Back where it began, it is still the same drag.
    map.mouseDragged(with: try mouse(.leftMouseDragged, x: 50))
    map.mouseUp(with: try mouse(.leftMouseUp, x: 50))
    #expect(told == ["dragged", "dragged", "lifted"])
  }

  private func mouse(_ type: NSEvent.EventType, x: CGFloat) throws -> NSEvent {
    try #require(
      NSEvent.mouseEvent(
        with: type,
        location: CGPoint(x: x, y: 30),
        modifierFlags: [],
        timestamp: 0,
        windowNumber: 0,
        context: nil,
        eventNumber: 0,
        clickCount: 1,
        pressure: 1
      )
    )
  }
}
