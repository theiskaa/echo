import AppKit
import Testing

extension NSWindow {
  /// Clicks at `point`, from the content's top-left corner, with the events a mouse's click makes, so whatever lies on
  /// top there gets it, as a person's click does. SwiftUI answers one only in a window on the screen, so for the click
  /// this one stands behind every other, clear, the person's own mouse going through it.
  func click(at point: CGPoint) throws {
    let content = try #require(contentView)
    alphaValue = 0
    ignoresMouseEvents = true
    animationBehavior = .none
    orderBack(nil)
    defer { orderOut(nil) }
    content.layoutSubtreeIfNeeded()
    displayIfNeeded()
    let place = CGPoint(x: point.x, y: content.bounds.height - point.y)
    sendEvent(try .mouse(.leftMouseDown, at: place, in: self))
    sendEvent(try .mouse(.leftMouseUp, at: place, in: self))
  }
}
