import AppKit
import EchoWire
import Testing

@testable import EchoHost

@MainActor
struct PointerShapesTests {
  init() {
    // AppKit's cursors have their images only once the app exists, as it always does in Echo.
    _ = NSApplication.shared
  }

  @Test("a cursor that matches AppKit's I-beam by image and hot spot goes as shape 2")
  func iBeam() {
    let iBeam = NSCursor(image: NSCursor.iBeam.image, hotSpot: NSCursor.iBeam.hotSpot)
    #expect(PointerShapes.shape(of: iBeam) == .iBeam)
    #expect(PointerShape.iBeam.rawValue == 2)
  }

  @Test("cursors of the same size and hot spot as the arrow, and each resize direction, are told apart")
  func alike() {
    #expect(PointerShapes.shape(of: .arrow) == .arrow)
    #expect(PointerShapes.shape(of: .operationNotAllowed) == .notAllowed)
    #expect(PointerShapes.shape(of: .dragCopy) == .copy)
    #expect(PointerShapes.shape(of: .contextualMenu) == .contextualMenu)
    #expect(
      PointerShapes.shape(of: .frameResize(position: .bottomRight, directions: .all)) == .resizeTopLeftBottomRight
    )
    #expect(
      PointerShapes.shape(of: .frameResize(position: .topRight, directions: .inward)) == .resizeTopRightBottomLeft
    )
    #expect(PointerShapes.shape(of: .columnResize(directions: .left)) == .resizeLeftRight)
    #expect(PointerShapes.shape(of: .rowResize(directions: .down)) == .resizeUpDown)
  }

  @Test("a cursor that matches none of AppKit's goes as the arrow")
  func unknown() {
    let moved = NSCursor(image: NSCursor.iBeam.image, hotSpot: .zero)
    #expect(PointerShapes.shape(of: moved) == .arrow)
    let size = NSSize(width: 16, height: 16)
    let brush = NSImage(size: size, flipped: false) { rect in
      NSColor.red.setFill()
      rect.fill()
      return true
    }
    #expect(PointerShapes.shape(of: NSCursor(image: brush, hotSpot: .zero)) == .arrow)
    #expect(PointerShapes.shape(of: nil) == .arrow)
  }
}
