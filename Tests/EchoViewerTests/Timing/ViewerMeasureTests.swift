import EchoWire
import Foundation
import Testing

@testable import EchoViewer

struct ViewerMeasureTests {
  private static let millisecond: UInt64 = 1_000_000

  private static func frame(capturedAt: UInt64, encodedAt: UInt64, key: Bool = false) -> Frame {
    guard
      let frame = Frame(
        id: 1,
        generation: 1,
        flags: key ? .keyFrame : [],
        qp: 30,
        capturedAt: capturedAt,
        encodedAt: encodedAt,
        parameterSets: key ? [Data([1])] : [],
        units: Data([0, 0, 0, 1, 2])
      )
    else {
      fatalError("not a frame")
    }
    return frame
  }

  @Test("a second's line names the run by its first capture, as the shared Mac does, and times across the clocks")
  func line() {
    let measure = ViewerMeasure()
    let ms = Self.millisecond
    measure.begin()
    measure.arrived(Self.frame(capturedAt: 100 * ms, encodedAt: 110 * ms, key: true), at: 20 * ms, bytes: 3_000)
    measure.replied(roundTrip: .milliseconds(12), offset: Int64(100 * ms))
    measure.arrived(Self.frame(capturedAt: 120 * ms, encodedAt: 130 * ms), at: 50 * ms, bytes: 1_000)
    measure.decoding(received: 50 * ms, began: 52 * ms, waiting: 1, drawn: false)
    measure.decoded(began: 52 * ms, ended: 60 * ms)
    #expect(measure.line(at: 500 * ms) == nil)
    let line = measure.line(at: 1_020 * ms)
    #expect(line?.hasPrefix("run=\(String(100 * ms, radix: 16)) side=viewer span=1000") == true)
    #expect(line?.contains("frames=2 keys=1 repairs=0 kb=4 largest=3 skipped=1 dropped=0 unaligned=1") == true)
    #expect(line?.contains("transit=1/20/") == true)
    #expect(line?.contains("age=1/30/") == true)
    #expect(line?.contains("queued=1/2/5:1 behind=1/1/1:1 decode=1/8/") == true)
    #expect(line?.contains("rtt=1/12/") == true)
  }

  @Test("a new run starts afresh, its clocks unaligned until the first reply on its link")
  func newRun() {
    let measure = ViewerMeasure()
    measure.replied(roundTrip: .milliseconds(5), offset: 0)
    measure.begin()
    measure.arrived(Self.frame(capturedAt: 7, encodedAt: 8), at: 9, bytes: 10)
    let last = measure.last(at: 9)
    #expect(last?.contains("run=7 side=viewer span=0 frames=1") == true)
    #expect(measure.last(at: 9) == nil)
  }
}
