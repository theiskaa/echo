import AppKit
import Testing

extension NSEvent {
  /// A move of the mouse, or its button's press, drag or release in a single click, at `point` of `window`.
  @MainActor
  static func mouse(_ type: EventType, at point: CGPoint, in window: NSWindow) throws -> NSEvent {
    try #require(
      NSEvent.mouseEvent(
        with: type,
        location: point,
        modifierFlags: [],
        timestamp: .zero,
        windowNumber: window.windowNumber,
        context: nil,
        eventNumber: .zero,
        clickCount: type == .mouseMoved ? 0 : 1,
        pressure: type == .mouseMoved ? 0 : 1
      )
    )
  }
}
