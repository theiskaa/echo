import CoreGraphics
import Testing

@testable import EchoUI

struct PadFaceLayoutTests {
  @Test("The pad's border is a whole number of pixels on every screen, so its four sides draw alike")
  func borderIsWholePixels() {
    for scale: CGFloat in [1, 2, 3] {
      let pixels = PadFaceLayout.border(at: scale) * scale
      #expect(pixels == pixels.rounded())
    }
  }

  @Test("The pad's border is the whole number of pixels nearest the one asked for")
  func borderIsNearest() {
    #expect(PadFaceLayout.border(at: 3) * 3 == 3)
    #expect(PadFaceLayout.border(at: 2) * 2 == 2)
  }

  @Test("The pad's border is never thinner than one pixel")
  func borderIsAtLeastOnePixel() {
    #expect(PadFaceLayout.border(at: 1) >= 1)
  }
}
