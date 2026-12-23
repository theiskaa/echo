import Foundation
import Testing

@testable import EchoHost

struct HostMeasureTests {
  private static let millisecond: UInt64 = 1_000_000

  private static func frame(
    id: UInt32,
    capturedAt: UInt64,
    came: UInt64 = 0,
    started: UInt64,
    encodedAt: UInt64,
    key: Bool = false,
    bytes: Int = 2_000,
    cuts: Int = 0,
    captures: Int = 0
  ) -> EncodedFrame {
    var frame = EncodedFrame(
      id: id,
      generation: 1,
      qp: key ? 30 : 22,
      isKey: key,
      isSharpening: false,
      parameterSets: [],
      units: Data(count: bytes),
      capturedAt: capturedAt,
      encodedAt: encodedAt
    )
    frame.notes = FrameNotes(
      came: came,
      encodeStarted: started,
      width: 1600,
      height: 1000,
      rate: 800_000,
      delivered: 600_000,
      cuts: cuts,
      roundTrip: 6 * millisecond,
      usualRoundTrip: 23 * millisecond,
      inFlight: 4_000,
      captures: captures
    )
    return frame
  }

  @Test("a second's line names the run by its first frame, spreads each stage, and counts captures and clumps")
  func line() {
    var measure = HostMeasure()
    let ms = Self.millisecond
    let first = Self.frame(
      id: 1,
      capturedAt: 0x10 * ms,
      started: 20 * ms,
      encodedAt: 30 * ms,
      key: true,
      cuts: 1,
      captures: 2
    )
    measure.left(first, handing: 30 * ms, handed: 31 * ms, waiting: 0)
    let second = Self.frame(id: 2, capturedAt: 40 * ms, started: 41 * ms, encodedAt: 49 * ms, cuts: 3, captures: 5)
    measure.left(second, handing: 65 * ms, handed: 65 * ms, waiting: 1)
    #expect(measure.line(at: 500 * ms) == nil)
    let line = measure.line(at: 1_030 * ms)
    let run = "\(String(0x10 * ms, radix: 16))-\(String(30 * ms, radix: 16))"
    #expect(measure.run == run)
    #expect(line?.hasPrefix("run=\(run) side=mac span=1000 size=1600x1000") == true)
    #expect(line?.contains("frames=2 keys=1 repairs=0 kb=4 largest=2 dropped=0 captures=3 clumps=1/0/0/0") == true)
    #expect(line?.contains("wait=2/16/0:1,17:1") == true)
    #expect(line?.contains("behind=2/1/0:1,1:1") == true)
    #expect(line?.contains("qp=2/30/22:1,30:1") == true)
    #expect(line?.contains("cuts=2 forgot=0 resets=0 base=6 usual=23 flight=4") == true)
  }

  @Test("a picture already old as it came is told from one that waited here for its encode")
  func came() {
    var measure = HostMeasure()
    let ms = Self.millisecond
    let old = Self.frame(id: 1, capturedAt: 0, came: 18 * ms, started: 20 * ms, encodedAt: 30 * ms)
    measure.left(old, handing: 130 * ms, handed: 131 * ms, waiting: 0)
    let slow = measure.slow(old, handing: 130 * ms, handed: 131 * ms, waiting: 0)
    #expect(slow?.contains("came=18 held=20 encode=10") == true)
    let first = measure.last(at: 200 * ms)
    #expect(first?.contains("came=1/18/17:1 held=1/20/18:1") == true)
    let kept = Self.frame(id: 2, capturedAt: 200 * ms, came: 202 * ms, started: 220 * ms, encodedAt: 230 * ms)
    measure.left(kept, handing: 230 * ms, handed: 231 * ms, waiting: 0)
    let second = measure.last(at: 300 * ms)
    #expect(second?.contains("came=1/2/5:1 held=1/20/18:1") == true)
  }

  @Test("each line counts afresh, and the run keeps its name")
  func afresh() {
    var measure = HostMeasure()
    let ms = Self.millisecond
    measure.left(Self.frame(id: 1, capturedAt: 5, started: 6, encodedAt: 7), handing: 7, handed: 8, waiting: 0)
    _ = measure.line(at: 2_000 * ms)
    #expect(measure.line(at: 4_000 * ms) == nil)
    measure.left(Self.frame(id: 2, capturedAt: 9, started: 9, encodedAt: 9), handing: 9, handed: 9, waiting: 0)
    let last = measure.last(at: 4_000 * ms)
    #expect(last?.hasPrefix("run=5-7 ") == true)
  }

  @Test("a frame slow to leave is told by its generation and number with its stages, and only so many a line")
  func slow() {
    var measure = HostMeasure()
    let ms = Self.millisecond
    let quick = Self.frame(id: 1, capturedAt: 0, started: 2 * ms, encodedAt: 10 * ms)
    measure.left(quick, handing: 11 * ms, handed: 12 * ms, waiting: 0)
    #expect(measure.slow(quick, handing: 11 * ms, handed: 12 * ms, waiting: 0) == nil)
    let late = Self.frame(id: 2, capturedAt: 20 * ms, started: 22 * ms, encodedAt: 30 * ms)
    measure.left(late, handing: 90 * ms, handed: 150 * ms, waiting: 2)
    let line = measure.slow(late, handing: 90 * ms, handed: 150 * ms, waiting: 2)
    #expect(line?.contains("side=macframe gen=1 id=2 key=0 repair=0 qp=22 kb=2") == true)
    #expect(line?.contains("held=2 encode=8 wait=60 handing=60 age=130 behind=2 flight=4 rate=800") == true)
    for _ in 0..<20 {
      _ = measure.slow(late, handing: 90 * ms, handed: 150 * ms, waiting: 2)
    }
    #expect(measure.slow(late, handing: 90 * ms, handed: 150 * ms, waiting: 2) == nil)
    _ = measure.line(at: 2_000 * ms)
    #expect(measure.slow(late, handing: 90 * ms, handed: 150 * ms, waiting: 2) != nil)
  }

  @Test("a frame whose encode alone took long is told, though it left at once")
  func slowEncode() {
    var measure = HostMeasure()
    let ms = Self.millisecond
    let frame = Self.frame(id: 1, capturedAt: 0, started: 2 * ms, encodedAt: 67 * ms)
    measure.left(frame, handing: 68 * ms, handed: 69 * ms, waiting: 0)
    let line = measure.slow(frame, handing: 68 * ms, handed: 69 * ms, waiting: 0)
    #expect(line?.contains("encode=65 wait=1 handing=1") == true)
  }
}
