import EchoViewer
import Testing

@testable import EchoFront

struct PictureKeepingTests {
  // A coarse sharpening frame of `generation`, which takes a sharp still's place only once one is enough.
  private func coarse(_ generation: UInt32, _ frame: UInt32) -> PictureTag {
    PictureTag(generation: generation, frame: frame, qp: 40, isSharpening: true)
  }

  @Test("a frame that lands after a newer one of its generation is not kept, and one of a new generation is")
  func late() {
    var keeping = PictureKeeping()
    let newer = keeping.drew(coarse(1, 5))
    let late = keeping.drew(coarse(1, 3))
    #expect(newer == .nothing)
    #expect(late == nil)
    #expect(keeping.tag == coarse(1, 5))
    let next = keeping.drew(coarse(2, 1))
    #expect(next == .nothing)
    #expect(keeping.count == 2)
  }

  @Test("a frame of a generation before one that already landed is not kept, even past the largest generation number")
  func lateGeneration() {
    var keeping = PictureKeeping()
    _ = keeping.drew(coarse(1, 9))
    _ = keeping.drew(coarse(2, 1))
    #expect(keeping.drew(coarse(1, 10)) == nil)
    #expect(keeping.tag == coarse(2, 1))
    var wrapping = PictureKeeping()
    _ = wrapping.drew(coarse(.max, 4))
    #expect(wrapping.drew(coarse(.zero, 1)) == .nothing)
    #expect(wrapping.drew(coarse(.max, 5)) == nil)
    #expect(wrapping.tag == coarse(.zero, 1))
  }

  @Test("a new session keeps its first frames whatever the one before drew, each frame tagged with its own session")
  func newSessionCounts() {
    var keeping = PictureKeeping()
    _ = keeping.drew(coarse(5, 1))
    keeping.newSession()
    #expect(keeping.session == 1)
    #expect(keeping.keptSession == 0)
    keeping.forget()
    #expect(keeping.session == 1)
    #expect(keeping.drew(coarse(1, 1)) == .nothing)
    #expect(keeping.keptSession == 1)
  }

  @Test("the generation awaited tells its first frame, then the one that takes the still's place ends the wait")
  func awaited() {
    var keeping = PictureKeeping()
    keeping.await(2, bar: StillSwap.detailed, stale: nil)
    #expect(keeping.awaitsFirst(of: 2))
    let first = keeping.drew(coarse(2, 1))
    #expect(first == .first)
    #expect(!keeping.awaitsFirst(of: 2))
    let again = keeping.drew(coarse(2, 1))
    #expect(again == .nothing)
    let fine = keeping.drew(PictureTag(generation: 2, frame: 2, qp: 20, isSharpening: true))
    #expect(fine == .drawn(fades: true))
    #expect(keeping.awaited == nil)
  }

  @Test("frames of the generation awaited from before the display's size changed don't count")
  func stale() {
    var keeping = PictureKeeping()
    keeping.await(3, bar: nil, stale: 4)
    let old = keeping.drew(coarse(3, 4))
    #expect(old == nil)
    #expect(keeping.lastFrame(of: 3) == 4)
    let new = keeping.drew(coarse(3, 5))
    #expect(new == .drawn(fades: true))
    #expect(keeping.lastFrame(of: 3) == 5)
  }

  @Test("enough ends the wait at once where a frame came, else lets the next frame end it")
  func enough() {
    var keeping = PictureKeeping()
    keeping.await(1, bar: StillSwap.detailed, stale: nil)
    let early = keeping.enough(1)
    #expect(!early)
    let coarseFirst = keeping.drew(coarse(1, 1))
    #expect(coarseFirst == .drawn(fades: true))
    keeping.await(2, bar: StillSwap.detailed, stale: nil)
    let first = keeping.drew(coarse(2, 1))
    #expect(first == .first)
    let other = keeping.enough(3)
    #expect(!other)
    let ended = keeping.enough(2)
    #expect(ended)
    #expect(keeping.awaited == nil)
  }

  @Test("forgetting keeps the count and the session's newest frame, and a new session drops only the newest")
  func forget() {
    var keeping = PictureKeeping()
    _ = keeping.drew(coarse(1, 7))
    keeping.await(2, bar: nil, stale: nil)
    keeping.forget()
    #expect(keeping.tag == nil)
    #expect(keeping.awaited == nil)
    #expect(keeping.count == 1)
    let late = keeping.drew(coarse(1, 6))
    #expect(late == nil)
    keeping.newSession()
    let fresh = keeping.drew(coarse(1, 6))
    #expect(fresh == .nothing)
    #expect(keeping.count == 2)
  }

  @Test("a picture of the generation awaited that may not show yet is kept but shows no still, until the wait ends")
  func hiddenUntilShown() {
    var keeping = PictureKeeping()
    _ = keeping.drew(PictureTag(generation: 1, frame: 1, qp: 18))
    #expect(keeping.shows)
    keeping.await(2, bar: StillSwap.detailed, stale: nil)
    _ = keeping.drew(coarse(2, 1))
    #expect(keeping.tag == coarse(2, 1))
    #expect(!keeping.shows)
    _ = keeping.enough(2)
    #expect(keeping.shows)
  }
}
