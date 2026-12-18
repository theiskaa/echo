import CoreGraphics
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

struct StillSwapTests {
  private let coarseKey = PictureTag(generation: 2, frame: 1, qp: 44, isKey: true)
  private let fineKey = PictureTag(generation: 2, frame: 1, qp: 22, isKey: true)
  private let coarseSharpening = PictureTag(generation: 2, frame: 2, qp: 32, isSharpening: true)
  private let fineSharpening = PictureTag(generation: 2, frame: 3, qp: 22, isSharpening: true)
  private let coarseChange = PictureTag(generation: 2, frame: 4, qp: 40)

  @Test("a sharp still at the screen's pixels gives way only to a picture as fine, never to a coarse key frame")
  func sharpWaitsForDetail() {
    let bar = StillSwap.bar(over: StillSwap.Standing(detail: 1, qp: 18, covers: 1), detail: 1)
    #expect(StillSwap.reveal(coarseKey, bar: bar) == .wait)
    #expect(StillSwap.reveal(coarseSharpening, bar: bar) == .wait)
    #expect(StillSwap.reveal(fineSharpening, bar: bar) == .fade)
    #expect(StillSwap.reveal(fineKey, bar: bar) == .fade)
  }

  @Test("a clean still magnified past its pixels waits for a picture no blockier for the pixels it brings")
  func magnifiedCleanStillWaits() {
    let twice = StillSwap.bar(over: StillSwap.Standing(detail: 0.5, qp: 20, covers: 1), detail: 1)
    #expect(twice == 30)
    #expect(StillSwap.reveal(coarseKey, bar: twice) == .wait)
    #expect(StillSwap.reveal(PictureTag(generation: 2, frame: 1, qp: 30, isKey: true), bar: twice) == .fade)
  }

  @Test("a coarse still gives way to a new picture as coarse, so a slow link's key frame shows at once")
  func coarseStillGivesWay() {
    let bar = StillSwap.bar(over: StillSwap.Standing(detail: 1, qp: 42, covers: 1), detail: 1)
    #expect(StillSwap.reveal(coarseKey, bar: bar) == .fade)
  }

  @Test("a still covering less than three quarters of the new part gives way to its first picture, however coarse")
  func exposedShowsAtOnce() {
    let bar = StillSwap.bar(over: StillSwap.Standing(detail: 1, qp: 18, covers: 0.7), detail: 1)
    #expect(bar == nil)
    #expect(StillSwap.reveal(coarseKey, bar: bar) == .fade)
  }

  @Test("a picture that changes what shows takes a sharp still's place at once and unfaded, so typing never blends")
  func changeCuts() {
    let bar = StillSwap.bar(over: StillSwap.Standing(detail: 1, qp: 18, covers: 1), detail: 1)
    #expect(StillSwap.reveal(coarseChange, bar: bar) == .cut)
  }

  @Test("what stands is judged at the zoom the view rests at, over the share of the new part it covers")
  func standingAtRest() throws {
    let left = try #require(Region(x: 0, y: 0, width: 32_768, height: 65_535))
    let middle = try #require(Region(x: 16_384, y: 0, width: 32_768, height: 65_535))
    // A still 1,000 pixels across of the left half, where the view rests with the display 4,000 pixels across.
    let standing = StillSwap.Standing(pixels: 1_000, region: left, qp: 20, over: middle) { region in
      PictureParts.share(region).width * 4_000
    }
    #expect(abs(standing.detail - 0.5) < 0.001)
    #expect(abs(standing.covers - 0.5) < 0.001)
    #expect(standing.qp == 20)
  }

  @Test("a still whose screen isn't known yet judges nothing, and the first picture shows")
  func unknownJudgesNothing() {
    let standing = StillSwap.Standing(pixels: 1_000, region: nil, qp: 18, over: nil) { _ in .zero }
    #expect(StillSwap.bar(over: standing, detail: 1) == nil)
  }
}
