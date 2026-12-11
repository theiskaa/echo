import CoreGraphics
import Testing

@testable import EchoMobile

struct StillSwapTests {
  @Test("a still magnified past its pixels gives way to the new generation's first picture")
  func magnifiedGivesWay() {
    for magnified in [1.2, 2, 4, 8] as [CGFloat] {
      #expect(StillSwap.pictures(still: 1000, spans: 1000 * magnified) == 1)
    }
  }

  @Test("a still about as sharp as the screen waits for the pictures that sharpen the key frame")
  func sharpWaits() {
    for density in [0.9, 1, 1.5] as [CGFloat] {
      #expect(StillSwap.pictures(still: 1000 * density, spans: 1000) == StillSwap.sharpening)
    }
  }

  @Test("a still that spans nothing gives way at once")
  func nothingGivesWay() {
    #expect(StillSwap.pictures(still: 1000, spans: 0) == 1)
  }
}
