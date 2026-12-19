import CoreGraphics
import Testing

@testable import EchoMobile

struct StagePixelsTests {
  @Test("under Display Zoom's More Space the viewport is the panel's pixels")
  func moreSpace() {
    let pixels = StagePixels.of(CGSize(width: 1373, height: 954), nativeScale: 1.719077568134172)
    #expect(pixels == CGSize(width: 2360, height: 1640))
  }

  @Test("with Display Zoom off the native and point scales agree")
  func zoomOff() {
    let pixels = StagePixels.of(CGSize(width: 1180, height: 820), nativeScale: 2)
    #expect(pixels == CGSize(width: 2360, height: 1640))
  }
}
