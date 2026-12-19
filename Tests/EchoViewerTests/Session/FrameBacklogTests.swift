import Testing

@testable import EchoViewer

struct FrameBacklogTests {
  @Test("after a stall, the frames of a burst are passed over until only one waits behind, then drawn")
  func burst() {
    #expect([3, 2, 1, 0].map { FrameBacklog.draws(behind: $0, undrawn: .zero) } == [false, false, true, true])
  }

  @Test("two frames the network delivered together are both drawn")
  func pair() {
    #expect([1, 0].map { FrameBacklog.draws(behind: $0, undrawn: .zero) } == [true, true])
  }

  @Test("two seconds of frames waiting say the decoder stopped, and one fewer doesn't")
  func stopped() {
    #expect(!FrameBacklog.full(119))
    #expect(FrameBacklog.full(120))
  }

  @Test("a backlog that never drains still draws a frame once the picture has gone undrawn for a while")
  func neverDrains() {
    let just = FrameBacklog.longestUndrawn - .milliseconds(1)
    #expect(!FrameBacklog.draws(behind: 5, undrawn: just))
    #expect(FrameBacklog.draws(behind: 5, undrawn: FrameBacklog.longestUndrawn))
    #expect(FrameBacklog.draws(behind: 5, undrawn: nil))
  }

  @Test("a backlog that never drains still shows ten pictures a second: 100 ms undrawn draws, 99 ms doesn't")
  func tenASecond() {
    #expect(!FrameBacklog.draws(behind: 5, undrawn: .milliseconds(99)))
    #expect(FrameBacklog.draws(behind: 5, undrawn: .milliseconds(100)))
  }

  @Test("half a second of frames waiting says the decoder can't keep up, and fewer don't")
  func deepBacklog() {
    #expect(!FrameBacklog.overruns(29))
    #expect(FrameBacklog.overruns(30))
  }
}
