import CoreGraphics
import EchoViewer
import Testing

@testable import EchoMobile

struct StillSwapTests {
  private let coarseKey = PictureTag(generation: 2, frame: 1, qp: 44, isKey: true)
  private let fineKey = PictureTag(generation: 2, frame: 1, qp: 22, isKey: true)
  private let coarseSharpening = PictureTag(generation: 2, frame: 2, qp: 32, isSharpening: true)
  private let fineSharpening = PictureTag(generation: 2, frame: 3, qp: 22, isSharpening: true)
  private let coarseChange = PictureTag(generation: 2, frame: 4, qp: 40)

  @Test("a still magnified past its pixels is soft, and one about as sharp as the screen is sharp")
  func sharpness() {
    for magnified in [1.2, 2, 4, 8] as [CGFloat] {
      #expect(!StillSwap.isSharp(still: 1000, spans: 1000 * magnified))
    }
    for density in [0.9, 1, 1.5] as [CGFloat] {
      #expect(StillSwap.isSharp(still: 1000 * density, spans: 1000))
    }
    #expect(!StillSwap.isSharp(still: 1000, spans: 0))
  }

  @Test("a soft still gives way to the new generation's first picture, however coarse")
  func softGivesWayAtOnce() {
    #expect(StillSwap.reveals(coarseKey, overSharp: false))
  }

  @Test("a sharp still gives way only to a picture as fine, never to a coarse key frame or a coarse sharpening")
  func sharpWaitsForDetail() {
    #expect(!StillSwap.reveals(coarseKey, overSharp: true))
    #expect(!StillSwap.reveals(coarseSharpening, overSharp: true))
    #expect(StillSwap.reveals(fineSharpening, overSharp: true))
    #expect(StillSwap.reveals(fineKey, overSharp: true))
  }

  @Test("a sharp still gives way at once to a picture that changes what shows, so typing never hides behind it")
  func changeGivesWay() {
    #expect(StillSwap.reveals(coarseChange, overSharp: true))
  }
}
