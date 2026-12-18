import CoreGraphics
import Testing

@testable import EchoUI

struct SymbolInkTests {
  @Test("a symbol's ink is the bounds of the pixels it covers enough to be seen, whichever of a pixel's bytes says so")
  func bounds() {
    // Five pixels a row of two bytes each, three rows; covered at (1, 0), in a pixel's second byte only and just enough
    // at (3, 1), and too faintly to be seen at (4, 2).
    var pixels = [UInt8](repeating: 0, count: 10 * 3)
    pixels[1 * 2] = 200
    pixels[10 + 3 * 2 + 1] = TileLayout.inkFloor + 1
    pixels[20 + 4 * 2] = TileLayout.inkFloor
    let ink = SymbolInk.bounds(of: pixels, bytesPerRow: 10, bytesPerPixel: 2)
    #expect(ink == CGRect(x: 1, y: 0, width: 3, height: 2))
  }

  @Test("a symbol that covers no pixel has no ink")
  func nothingCovered() {
    #expect(SymbolInk.bounds(of: [UInt8](repeating: 0, count: 16), bytesPerRow: 8, bytesPerPixel: 4) == nil)
    #expect(SymbolInk.bounds(of: [], bytesPerRow: 0, bytesPerPixel: 4) == nil)
  }

  @Test("bytes past a row's last whole pixel, as a row's padding, are not ink")
  func padding() {
    // Two pixels of four bytes a row, padded to ten bytes.
    var pixels = [UInt8](repeating: 0, count: 10 * 2)
    pixels[8] = 255
    pixels[10 + 4] = 255
    #expect(SymbolInk.bounds(of: pixels, bytesPerRow: 10, bytesPerPixel: 4) == CGRect(x: 1, y: 1, width: 1, height: 1))
  }

  @Test("ink is grown until it fills its box one way, and placed at the middle of the area, wherever it sat in its box")
  func placedWide() {
    let place = SymbolInk.placed(
      CGSize(width: 16, height: 8),
      fitting: CGSize(width: 18, height: 16),
      in: CGSize(width: 24, height: 24)
    )
    #expect(place == CGRect(x: 3, y: 7.5, width: 18, height: 9))
  }

  @Test("tall ink is fitted by its height")
  func placedTall() {
    let place = SymbolInk.placed(
      CGSize(width: 5, height: 10),
      fitting: CGSize(width: 18, height: 16),
      in: CGSize(width: 24, height: 24)
    )
    #expect(place == CGRect(x: 8, y: 4, width: 8, height: 16))
  }

  @Test("ink of no size is placed nowhere")
  func placedEmpty() {
    #expect(SymbolInk.placed(.zero, fitting: CGSize(width: 18, height: 16), in: CGSize(width: 24, height: 24)) == .zero)
  }
}
