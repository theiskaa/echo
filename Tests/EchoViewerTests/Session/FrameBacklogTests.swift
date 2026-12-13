import Testing

@testable import EchoViewer

struct FrameBacklogTests {
  @Test("after a stall, the frames of a burst are passed over until only one waits behind, then drawn")
  func burst() {
    #expect([3, 2, 1, 0].map(FrameBacklog.draws(behind:)) == [false, false, true, true])
  }

  @Test("two frames the network delivered together are both drawn")
  func pair() {
    #expect([1, 0].map(FrameBacklog.draws(behind:)) == [true, true])
  }
}
