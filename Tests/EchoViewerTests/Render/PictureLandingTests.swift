import EchoTestSupport
import Testing

@testable import EchoViewer

struct PictureLandingTests {
  // The waits handed over, which a test ends when it chooses.
  private let waits = Recorder<@Sendable () -> Void>()

  private func later(_ work: @escaping @Sendable () -> Void) {
    waits.record(work)
  }

  @Test("a picture lands once, at the screen's word, and the wait after the GPU finished it tells nothing more")
  func landsOnce() async {
    let (told, tell) = AsyncStream<UInt64>.makeStream()
    let landing = PictureLanding(later: later) { time, _ in tell.yield(time) }
    landing.finished(drew: true) { 7 }
    landing.land(at: 5)
    landing.land(at: 9)
    // The wait after the GPU finished it ends, and the screen says again: neither counts.
    for wait in waits.all {
      wait()
    }
    landing.land(at: 11)
    tell.finish()
    var landed: [UInt64] = []
    for await time in told {
      landed.append(time)
    }
    #expect(landed == [5])
  }

  @Test("a picture the screen never says it showed lands once the wait after the GPU finished it is over")
  func landsWithoutTheScreen() async {
    let (told, tell) = AsyncStream<UInt64>.makeStream()
    let landing = PictureLanding(later: later) { time, _ in tell.yield(time) }
    landing.finished(drew: true) { 7 }
    for wait in waits.all {
      wait()
    }
    var landed = told.makeAsyncIterator()
    #expect(await landed.next() == 7)
    landing.land(at: 9)
    tell.finish()
    #expect(await landed.next() == nil)
  }

  @Test("what a landing holds, as its picture, goes as it lands and not once the wait after the GPU is over")
  func letsGoAsItLands() {
    final class Picture: Sendable {}
    weak var held: Picture?
    let landing: PictureLanding
    do {
      let picture = Picture()
      held = picture
      landing = PictureLanding(later: later) { _, _ in withExtendedLifetime(picture) {} }
    }
    landing.finished(drew: true) { 7 }
    #expect(held != nil)
    landing.land(at: 5)
    #expect(held == nil)
  }

  @Test("a picture the GPU failed lands as not drawn, whether the screen says or the wait ends")
  func failedLandsUndrawn() async {
    let drawn = Recorder<Bool>()
    let landing = PictureLanding(later: later) { _, isDrawn in drawn.record(isDrawn) }
    landing.finished(drew: false) { 7 }
    landing.land(at: 5)
    #expect(drawn.all == [false])
  }
}
