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

  @Test("a cursor that looks like AppKit's I-beam, drawn at another size, with its hot spot scaled, goes as shape 2")
  func iBeam() throws {
    let iBeam = NSCursor.iBeam
    for scale in [1, 1.5, 2] {
      let size = NSSize(width: iBeam.image.size.width * scale, height: iBeam.image.size.height * scale)
      let image = try Self.redrawn(iBeam.image, size: size, pixelsWide: 50)
      let hotSpot = CGPoint(x: iBeam.hotSpot.x * scale, y: iBeam.hotSpot.y * scale)
      #expect(image.tiffRepresentation != iBeam.image.tiffRepresentation)
      #expect(PointerShapes.shape(of: NSCursor(image: image, hotSpot: hotSpot)) == .iBeam)
    }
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
    let brush = NSImage(size: NSCursor.iBeam.image.size, flipped: false) { rect in
      NSColor.red.setFill()
      rect.fill()
      return true
    }
    #expect(PointerShapes.shape(of: NSCursor(image: brush, hotSpot: NSCursor.iBeam.hotSpot)) == .arrow)
    #expect(PointerShapes.shape(of: nil) == .arrow)
  }

  // The image drawn into a single bitmap of its own, `pixelsWide` across, shown at `size`.
  private static func redrawn(_ image: NSImage, size: NSSize, pixelsWide: Int) throws -> NSImage {
    let bitmap = try #require(
      NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixelsWide,
        pixelsHigh: Int(round(Double(pixelsWide) * size.height / size.width)),
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
      )
    )
    bitmap.size = size
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    image.draw(in: NSRect(origin: .zero, size: size))
    NSGraphicsContext.restoreGraphicsState()
    let redrawn = NSImage(size: size)
    redrawn.addRepresentation(bitmap)
    return redrawn
  }
}
