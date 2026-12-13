#if canImport(AppKit)
  import AppKit
  import EchoUI
  import EchoWire
  import Testing

  @testable import EchoMobile

  /// Each drawn pointer's point against its symbol's ink, drawn by AppKit, whose symbols are iOS's.
  struct CursorInkTests {
    // The size the symbols are measured at: large, so a pixel is a small share of the box.
    private static let measured: CGFloat = 100

    @Test("each shape's drawn point lies within a point of its symbol's own at the size the pointer is drawn")
    func pointsOnInk() throws {
      let shapes = (1...16)
        .compactMap(PointerShape.init(rawValue:))
      for shape in shapes {
        let look = CursorLook.look(shape)
        let ink = try #require(Ink(symbol: look.symbol, size: Self.measured))
        let expected = ink.point(for: shape)
        let scale = TouchLayout.cursor / Self.measured
        let across = abs(look.hotSpot.x - expected.x) * ink.box.width * scale
        let down = abs(look.hotSpot.y - expected.y) * ink.box.height * scale
        #expect(across <= 1 && down <= 1, "\(shape) is \(across), \(down) points off")
      }
    }

    /// Where a symbol's ink lies in its box, as shares of it from its top left.
    private struct Ink {
      let box: CGSize
      let left: CGFloat
      let right: CGFloat
      let top: CGFloat
      let bottom: CGFloat
      // Where its top row of ink runs across, and its leftmost column down.
      let topRow: ClosedRange<CGFloat>
      let leftColumn: ClosedRange<CGFloat>

      init?(symbol: String, size: CGFloat) {
        guard
          let image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?
            .withSymbolConfiguration(NSImage.SymbolConfiguration(pointSize: size, weight: .regular))
        else {
          return nil
        }
        let width = Int(image.size.width)
        let height = Int(image.size.height)
        guard
          let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: width,
            pixelsHigh: height,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
          )
        else {
          return nil
        }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        image.draw(in: NSRect(x: 0, y: 0, width: width, height: height))
        NSGraphicsContext.restoreGraphicsState()
        let inked = { (x: Int, y: Int) in (bitmap.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.5 }
        let columns = 0..<width
        let rows = 0..<height
        let pixels = rows.flatMap { y in columns.map { (x: $0, y: y) } }
          .filter { inked($0.x, $0.y) }
        let xs = pixels.map(\.x)
        let ys = pixels.map(\.y)
        guard let minX = xs.min(), let maxX = xs.max(), let minY = ys.min(), let maxY = ys.max() else {
          return nil
        }
        let row = pixels.filter { $0.y == minY }
          .map(\.x)
        let column = pixels.filter { $0.x == minX }
          .map(\.y)
        let w = CGFloat(width)
        let h = CGFloat(height)
        box = CGSize(width: w, height: h)
        left = CGFloat(minX) / w
        right = CGFloat(maxX + 1) / w
        top = CGFloat(minY) / h
        bottom = CGFloat(maxY + 1) / h
        topRow = CGFloat(row.min() ?? minX) / w...CGFloat((row.max() ?? maxX) + 1) / w
        leftColumn = CGFloat(column.min() ?? minY) / h...CGFloat((column.max() ?? maxY) + 1) / h
      }

      /// The symbol's own point for a shape: a tip's first ink, a beam's or a lens's middle, or the ink's middle.
      func point(for shape: PointerShape) -> CGPoint {
        switch shape {
        case .arrow, .copy, .link, .pointingHand, .contextualMenu:
          CGPoint(x: topRow.lowerBound, y: top)
        case .iBeam:
          CGPoint(x: Self.middle(topRow), y: (top + bottom) / 2)
        case .zoomIn, .zoomOut:
          CGPoint(x: Self.middle(topRow), y: Self.middle(leftColumn))
        default:
          CGPoint(x: (left + right) / 2, y: (top + bottom) / 2)
        }
      }

      private static func middle(_ range: ClosedRange<CGFloat>) -> CGFloat {
        (range.lowerBound + range.upperBound) / 2
      }
    }
  }
#endif
