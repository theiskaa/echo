import EchoTestSupport
import Testing

@testable import EchoViewer

struct PictureLandingTests {
  @Test("a picture lands once, at the screen's word, and the wait after the GPU finished it tells nothing more")
  func landsOnce() async {
    let (told, tell) = AsyncStream<UInt64>.makeStream()
    let (waited, waitEnds) = AsyncStream<Void>.makeStream()
    let landing = PictureLanding(waits: .milliseconds(10)) { time, _ in tell.yield(time) }
    landing.finished(drew: true) {
      waitEnds.yield()
      return 7
    }
    landing.land(at: 5)
    landing.land(at: 9)
    // The wait after the GPU finished it ends, and the screen says again: neither counts.
    var ends = waited.makeAsyncIterator()
    await ends.next()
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
    let landing = PictureLanding(waits: .milliseconds(10)) { time, _ in tell.yield(time) }
    landing.finished(drew: true) { 7 }
    var landed = told.makeAsyncIterator()
    #expect(await landed.next() == 7)
    landing.land(at: 9)
    tell.finish()
    #expect(await landed.next() == nil)
  }

  @Test("a picture the GPU failed lands as not drawn, whether the screen says or the wait ends")
  func failedLandsUndrawn() async {
    let drawn = Recorder<Bool>()
    let landing = PictureLanding(waits: .seconds(60)) { _, isDrawn in drawn.record(isDrawn) }
    landing.finished(drew: false) { 7 }
    landing.land(at: 5)
    #expect(drawn.all == [false])
  }
}
