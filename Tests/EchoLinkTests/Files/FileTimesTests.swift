import EchoTestSupport
import Synchronization
import Testing

@testable import EchoLink

struct FileTimesTests {
  @Test(
    "the sender's median and 95th percentile of credit back take the loop with that share of the loops below it",
    arguments: RankSample.all
  )
  func upperRank(_ sample: RankSample) {
    let now = Mutex(Duration.zero)
    var times = FileTimes(now: { now.withLock { $0 } })
    for value in sample.values {
      times.left(1)
      now.withLock { $0 += .milliseconds(value) }
      times.given(1)
    }
    let (p50, p95) = sample.upper ?? (0, 0)
    #expect(times.sending.contains("credit back p50 \(p50) ms, p95 \(p95) ms, \(sample.values.count) loops"))
  }

  @Test("a sender's line with no credit back yet gives its median and 95th percentile as none")
  func noLoops() {
    let now = Mutex(Duration.seconds(3))
    let times = FileTimes(now: { now.withLock { $0 } })
    now.withLock { $0 += .milliseconds(250) }
    let line = "in 250 ms: credit 0 ms, pace 0 ms, send 0 ms, blocks 0 ms; credit back p50 0 ms, p95 0 ms, 0 loops"
    #expect(times.sending == line)
  }

  @Test("a sender's line gives its time and waits, and each loop from the last piece a credit covered to the credit")
  func sendingLine() {
    let now = Mutex(Duration.seconds(7))
    let at: (Int) -> Void = { milliseconds in now.withLock { $0 = .seconds(7) + .milliseconds(milliseconds) } }
    var times = FileTimes(now: { now.withLock { $0 } })
    times.left(10)
    at(10)
    times.left(10)
    // Both pieces at once: the loop runs from the second, 90 ms, where the first would make it 100 ms.
    at(100)
    times.given(20)
    times.left(10)
    at(120)
    times.given(10)
    at(130)
    times.left(10)
    at(430)
    times.given(10)
    times.waiting = .milliseconds(5)
    times.pacing = .milliseconds(6)
    times.handing = .milliseconds(7)
    times.making = .milliseconds(8)
    at(500)
    let line =
      "in 500 ms: credit 5 ms, pace 6 ms, send 7 ms, blocks 8 ms; credit back p50 90 ms, p95 300 ms, 3 loops"
    #expect(times.sending == line)
  }

  @Test("a receiver's line gives its time since it began, its waits, its writing and unpacking, and its credits")
  func receivingLine() {
    let now = Mutex(Duration.seconds(1))
    var times = FileTimes(now: { now.withLock { $0 } })
    times.waiting = .milliseconds(1_200)
    times.handing = .milliseconds(900)
    times.unpacking = .milliseconds(300)
    times.credits = 4
    now.withLock { $0 += .milliseconds(2_500) }
    #expect(times.receiving == "in 2500 ms: waiting 1200 ms, writing 900 ms, unpacking 300 ms, 4 credits")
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
