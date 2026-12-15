import Testing

@testable import EchoLink

struct FileTimesTests {
  @Test("a sender's line with no credit back yet gives its median and 95th percentile as none")
  func noLoops() {
    let times = FileTimes(now: { .zero })
    #expect(times.sending.hasSuffix("credit back p50 0 ms, p95 0 ms, 0 loops"))
  }

  @Test("each credit that covers bytes sent is one loop of the sender's line")
  func loops() {
    var times = FileTimes(now: { .zero })
    times.left(10)
    times.left(10)
    times.given(10)
    times.given(5)
    times.given(5)
    #expect(times.sending.hasSuffix(" 2 loops"))
  }

  @Test("a credit covering many pieces at once is one loop, a partial one none, and pieces costing nothing are skipped")
  func manyAtOnce() {
    var times = FileTimes(now: { .zero })
    for cost in [10, 0, 20, 30, 0, 40] {
      times.left(cost)
    }
    times.given(5)
    #expect(times.sending.hasSuffix(" 0 loops"))
    times.given(5)
    #expect(times.sending.hasSuffix(" 1 loops"))
    times.given(50)
    #expect(times.sending.hasSuffix(" 2 loops"))
    times.given(39)
    #expect(times.sending.hasSuffix(" 2 loops"))
    times.given(1)
    #expect(times.sending.hasSuffix(" 3 loops"))
    times.given(100)
    #expect(times.sending.hasSuffix(" 3 loops"))
  }

  @Test("a long transfer's credits are each one loop, in the order they came")
  func long() {
    var times = FileTimes(now: { .zero })
    for _ in 0..<20_000 {
      times.left(65_541)
    }
    for _ in 0..<10_000 {
      times.given(2 * 65_541)
    }
    #expect(times.sending.hasSuffix(" 10000 loops"))
  }
}
