import Testing

@testable import EchoLink

struct FileTimesTests {
  @Test("a sender's line with no credit back yet gives its median and 95th percentile as none")
  func noLoops() {
    let times = FileTimes()
    #expect(times.sending.hasSuffix("credit back p50 0 ms, p95 0 ms, 0 loops"))
  }

  @Test("each credit that covers bytes sent is one loop of the sender's line")
  func loops() {
    var times = FileTimes()
    times.left(10)
    times.left(10)
    times.given(10)
    times.given(5)
    times.given(5)
    #expect(times.sending.hasSuffix(" 2 loops"))
  }
}
