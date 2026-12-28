import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoViewer

struct StatsTests {
  private let millisecond: UInt64 = 1_000_000

  @Test("each stage is measured on one clock: the shared Mac's times move onto this Mac's by the offset")
  func stages() throws {
    let record = try Self.record(
      capturedAt: 10 * millisecond,
      encodedAt: 27 * millisecond,
      received: 1_036 * millisecond
    )
    let timing = FrameTiming(
      record,
      decoded: 1_041 * millisecond,
      presented: 1_049 * millisecond,
      offset: -1_000_000_000
    )
    #expect(timing.encode == .milliseconds(17))
    #expect(timing.network == .milliseconds(9))
    #expect(timing.decode == .milliseconds(5))
    #expect(timing.present == .milliseconds(8))
    #expect(timing.glass == .milliseconds(39))
  }

  @Test("a stage the clocks' small error makes negative counts as none")
  func negative() throws {
    let record = try Self.record(
      capturedAt: 100 * millisecond,
      encodedAt: 110 * millisecond,
      received: 100 * millisecond
    )
    let timing = FrameTiming(record, decoded: 101 * millisecond, presented: 102 * millisecond, offset: 0)
    #expect(timing.network == .zero)
  }

  @Test("frames older than five seconds are let go as new ones come, whether or not anyone reads the summary")
  func bounded() throws {
    var stats = Stats()
    stats.add(try Self.timing(presentedAt: 10_000 * millisecond, glass: 900 * millisecond))
    stats.add(try Self.timing(presentedAt: 16_000 * millisecond, glass: 40 * millisecond))
    // Read as of the first frame, when reading itself lets nothing go.
    let summary = stats.summary(at: 10_000 * millisecond, arrived: 0)
    #expect(summary?.glassSlowest == .milliseconds(40))
  }

  @Test("percentiles cover five seconds, the rate one, and the slowest twentieth sets the 95th percentile")
  func windows() throws {
    var stats = Stats()
    let start: UInt64 = 10_000 * millisecond
    for index in 0..<40 {
      let at = start + UInt64(index) * 100 * millisecond
      let glass = index.isMultiple(of: 20) ? 900 * millisecond : 40 * millisecond
      stats.add(try Self.timing(presentedAt: at, glass: glass))
    }
    let latest = stats.summary(at: start + 3_950 * millisecond, arrived: 0)
    let summary = try #require(latest)
    #expect(summary.framesPerSecond == 10)
    #expect(summary.glass == .milliseconds(40))
    #expect(summary.glassSlowest == .milliseconds(900))
    #expect(summary.late == 2)
  }

  @Test(
    "the median and 95th percentile take the value with that share of the frames below it",
    arguments: RankSample.all
  )
  func upperRank(_ sample: RankSample) throws {
    var stats = Stats()
    let start: UInt64 = 10_000 * millisecond
    for (index, value) in sample.values.enumerated() {
      let at = start + UInt64(index) * 10 * millisecond
      stats.add(try Self.timing(presentedAt: at, glass: UInt64(value) * millisecond))
    }
    let summary = stats.summary(at: start + UInt64(sample.values.count) * 10 * millisecond, arrived: 0)
    #expect(summary?.glass == sample.upper.map { .milliseconds($0.p50) })
    #expect(summary?.glassSlowest == sample.upper.map { .milliseconds($0.p95) })
    #expect(summary?.network == sample.upper.map { .milliseconds($0.p50) })
  }

  @Test("sharpening steps show an old picture finer, so they stay out of glass to glass")
  func sharpening() throws {
    var stats = Stats()
    stats.add(try Self.timing(presentedAt: 2_000 * millisecond, glass: 40 * millisecond))
    stats.add(try Self.timing(presentedAt: 2_400 * millisecond, glass: 400 * millisecond, sharpening: true))
    let latest = stats.summary(at: 2_500 * millisecond, arrived: 0)
    let summary = try #require(latest)
    #expect(summary.glassSlowest == .milliseconds(40))
    #expect(summary.framesPerSecond == 2)
  }

  @Test("data a second counts every frame that arrived in that second, drawn or not")
  func data() throws {
    var stats = Stats()
    let start: UInt64 = 10_000 * millisecond
    stats.begin(at: start, arrived: 500)
    // Three frames of 1,000 bytes arrive, and one of them is drawn.
    stats.add(try Self.timing(presentedAt: start + 500 * millisecond, glass: 40 * millisecond))
    let first = stats.summary(at: start + 1_000 * millisecond, arrived: 3_500)
    #expect(first?.bytesPerSecond == 3_000)
    // Two more by a summary two seconds later, then none.
    stats.add(try Self.timing(presentedAt: start + 1_010 * millisecond, glass: 40 * millisecond))
    let late = stats.summary(at: start + 3_000 * millisecond, arrived: 5_500)
    #expect(late?.bytesPerSecond == 1_000)
    let still = stats.summary(at: start + 4_000 * millisecond, arrived: 5_500)
    #expect(still?.bytesPerSecond == 0)
  }

  @Test("data that arrived while nothing was drawn isn't counted in the first second something is drawn again")
  func dataUndrawn() throws {
    var stats = Stats()
    let start: UInt64 = 10_000 * millisecond
    stats.begin(at: start, arrived: 0)
    let undrawn = stats.summary(at: start + 9_000 * millisecond, arrived: 90_000)
    #expect(undrawn == nil)
    stats.add(try Self.timing(presentedAt: start + 9_500 * millisecond, glass: 40 * millisecond))
    let drawn = stats.summary(at: start + 10_000 * millisecond, arrived: 91_000)
    #expect(drawn?.bytesPerSecond == 1_000)
  }

  @Test("before any frame there is no summary, rather than zeros that look like results")
  func empty() {
    var stats = Stats()
    let summary = stats.summary(at: 1, arrived: 0)
    #expect(summary == nil)
  }

  private static func timing(presentedAt: UInt64, glass: UInt64, sharpening: Bool = false) throws -> FrameTiming {
    let record = try record(
      capturedAt: presentedAt - glass,
      encodedAt: presentedAt - glass,
      received: presentedAt,
      sharpening: sharpening
    )
    return FrameTiming(record, decoded: presentedAt, presented: presentedAt, offset: 0)
  }

  private static func record(
    capturedAt: UInt64,
    encodedAt: UInt64,
    received: UInt64,
    sharpening: Bool = false
  ) throws -> FrameRecord {
    let frame = try #require(
      Frame(
        id: 1,
        generation: 1,
        flags: sharpening ? .sharpening : [],
        qp: 30,
        capturedAt: capturedAt,
        encodedAt: encodedAt,
        parameterSets: [],
        units: Data(count: 1_000)
      )
    )
    return FrameRecord(frame, received: received)
  }
}
