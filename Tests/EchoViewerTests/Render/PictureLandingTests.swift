import EchoTestSupport
import Testing

@testable import EchoViewer

struct PictureLandingTests {
  @Test("a picture lands once, at the screen's word, and the wait after the GPU finished it tells nothing more")
  func landsOnce() {
    let landed = Recorder<UInt64>()
    let landing = PictureLanding { landed.record($0) }
    landing.land(at: 5)
    landing.land(at: 9)
    #expect(landed.all == [5])
  }

  @Test("a picture the screen never says it showed lands a short wait after the GPU finished it")
  func landsWithoutTheScreen() async {
    let (told, tell) = AsyncStream<UInt64>.makeStream()
    let landing = PictureLanding { tell.yield($0) }
    landing.finished { 7 }
    var landed = told.makeAsyncIterator()
    #expect(await landed.next() == 7)
  }
}
