#if os(macOS)
  import AppKit
  import SwiftUI
  import Testing

  @testable import EchoUI

  @MainActor
  struct HomeRowButtonTests {
    @Test("a touch that sweeps over a Mac's row taps nothing, and one that wanders in place still taps it")
    func sweepTapsNothing() throws {
      #expect(try taps(movedBy: []) == 1)
      #expect(try taps(movedBy: [4, 8, 4]) == 1)
      #expect(try taps(movedBy: [10, 40, 90, 160]) == 0)
      #expect(try taps(movedBy: [90, 10]) == 0)
    }

    // How often a press on a row taps it, which moves to each of `places` along it from where it landed and lifts at
    // the last. The window stands far off every screen, as SwiftUI hears a touch only in one that is up.
    private func taps(movedBy places: [CGFloat]) throws -> Int {
      var taps = 0
      let tap = { taps += 1 }
      let row = HomeRowButton(outline: Rectangle(), tap: tap) {
        Color.clear
          .frame(width: PreviewStates.phoneWidth, height: HomeLayout.row)
      }
      let window = NSWindow(
        contentRect: NSRect(x: -20_000, y: -20_000, width: PreviewStates.phoneWidth, height: HomeLayout.row),
        styleMask: [.borderless],
        backing: .buffered,
        defer: false
      )
      window.isReleasedWhenClosed = false
      window.contentView = NSHostingView(rootView: row)
      window.orderBack(nil)
      defer { window.close() }
      try send(.leftMouseDown, movedBy: 0, in: window)
      for place in places {
        try send(.leftMouseDragged, movedBy: place, in: window)
      }
      try send(.leftMouseUp, movedBy: places.last ?? 0, in: window)
      return taps
    }

    // Given to the window itself, never posted, and laid out after, when SwiftUI takes in what the touch changed.
    private func send(_ type: NSEvent.EventType, movedBy place: CGFloat, in window: NSWindow) throws {
      let event = NSEvent.mouseEvent(
        with: type,
        location: CGPoint(x: HomeLayout.row + place, y: HomeLayout.row / 2),
        modifierFlags: [],
        timestamp: .zero,
        windowNumber: window.windowNumber,
        context: nil,
        eventNumber: 0,
        clickCount: 1,
        pressure: 1
      )
      window.sendEvent(try #require(event))
      window.contentView?.needsLayout = true
      window.contentView?.layoutSubtreeIfNeeded()
    }
  }
#endif
