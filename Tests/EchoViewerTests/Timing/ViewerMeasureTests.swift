import EchoWire
import Foundation
import Testing

@testable import EchoViewer

struct ViewerMeasureTests {
  private static let millisecond: UInt64 = 1_000_000

  // What is kept of a frame of `bytes` bytes of picture, one of them a parameter set when it is a key frame, that
  // arrived `at`.
  private static func record(
    capturedAt: UInt64,
    encodedAt: UInt64,
    key: Bool = false,
    bytes: Int = 10,
    at received: UInt64
  ) -> FrameRecord {
    let sets = key ? [Data([1])] : []
    guard
      let frame = Frame(
        id: 1,
        generation: 1,
        flags: key ? .keyFrame : [],
        qp: 30,
        capturedAt: capturedAt,
        encodedAt: encodedAt,
        parameterSets: sets,
        units: Data(repeating: 1, count: bytes - sets.count)
      )
    else {
      fatalError("not a frame")
    }
    return FrameRecord(frame, received: received)
  }

  @Test("a second's line names the run by its first frame, as the shared Mac does, and times across the clocks")
  func line() {
    let measure = ViewerMeasure()
    let ms = Self.millisecond
    measure.begin()
    measure.arrived(Self.record(capturedAt: 100 * ms, encodedAt: 110 * ms, key: true, bytes: 3_000, at: 20 * ms))
    measure.replied(roundTrip: .milliseconds(12), offset: Int64(100 * ms))
    measure.arrived(Self.record(capturedAt: 120 * ms, encodedAt: 130 * ms, bytes: 1_000, at: 50 * ms))
    measure.decoding(received: 50 * ms, began: 52 * ms, waiting: 1, drawn: false)
    measure.decoded(began: 52 * ms, ended: 60 * ms)
    #expect(measure.line(at: 500 * ms, closest: nil) == nil)
    let line = measure.line(at: 1_020 * ms, closest: nil)
    let run = "\(String(100 * ms, radix: 16))-\(String(110 * ms, radix: 16))"
    #expect(line?.hasPrefix("run=\(run) side=viewer span=1000") == true)
    #expect(line?.contains("frames=2 keys=1 repairs=0 kb=4 largest=3 skipped=1 dropped=0 unaligned=1") == true)
    #expect(line?.contains("unaligned=1 clumps=1/0/0/0") == true)
    #expect(line?.contains("transit=1/20/") == true)
    #expect(line?.contains("age=1/30/") == true)
    #expect(line?.contains("queued=1/2/5:1 behind=1/1/1:1 decode=1/8/") == true)
    #expect(line?.contains("rtt=1/12/") == true)
  }

  @Test("a second's whole line keeps every count and spread a release build logs")
  func wholeLine() {
    let measure = ViewerMeasure()
    let ms = Self.millisecond
    measure.begin()
    measure.arrived(Self.record(capturedAt: 100 * ms, encodedAt: 110 * ms, key: true, bytes: 3_000, at: 20 * ms))
    measure.replied(roundTrip: .milliseconds(12), offset: Int64(100 * ms))
    measure.arrived(Self.record(capturedAt: 120 * ms, encodedAt: 130 * ms, bytes: 1_000, at: 50 * ms))
    measure.decoding(received: 50 * ms, began: 52 * ms, waiting: 1, drawn: false, dropped: 2)
    measure.decoded(began: 52 * ms, ended: 60 * ms)
    measure.inputSent(age: 3 * ms)
    let line = measure.line(at: 1_020 * ms, closest: 8_333_333)
    #expect(
      line == "run=5f5e100-68e7780 side=viewer span=1000 frames=2 keys=1 repairs=0 kb=4 largest=3 skipped=1 dropped=2 "
        + "unaligned=1 clumps=1/0/0/0 transit=1/20/18:1 age=1/30/20:1 queued=1/2/5:1 behind=1/1/1:1 decode=1/8/13:1 "
        + "present=0 glass=0 rtt=1/12/15:1 input=1/3/7:1 closest=8.3"
    )
  }

  @Test("a frame on the screen adds its present and glass times to the line")
  func presentedLine() {
    let measure = ViewerMeasure()
    let ms = Self.millisecond
    measure.begin()
    let record = Self.record(capturedAt: 100 * ms, encodedAt: 110 * ms, key: true, bytes: 3_000, at: 20 * ms)
    measure.arrived(record)
    measure.presented(FrameTiming(record, decoded: 30 * ms, presented: 34 * ms, offset: Int64(90 * ms)))
    let line = measure.last(at: 40 * ms)
    #expect(
      line == "run=5f5e100-68e7780 side=viewer span=20 frames=1 keys=1 repairs=0 kb=3 largest=3 skipped=0 dropped=0 "
        + "unaligned=1 clumps=0/0/0/0 transit=0 age=0 queued=0 behind=0 decode=0 present=1/4/9:1 glass=1/24/19:1 rtt=0 "
        + "input=0 closest=-"
    )
  }

  #if DEBUG
    @Test("a debug build's measure times a new picture's way to the screen, from the viewport told")
    func cropLine() {
      let measure = ViewerMeasure()
      let ms = Self.millisecond
      measure.begin()
      measure.asked(at: 5 * ms)
      let started = StreamStarted(
        generation: 1,
        display: 1,
        width: 1040,
        height: 780,
        region: Region(x: 0, y: 0, width: 30_000, height: 30_000)
      )
      measure.started(started, at: 10 * ms)
      let record = Self.record(capturedAt: 100 * ms, encodedAt: 110 * ms, key: true, bytes: 3_000, at: 20 * ms)
      measure.arrived(record)
      let timing = FrameTiming(record, decoded: 30 * ms, presented: 34 * ms, offset: Int64(90 * ms))
      measure.presented(timing)
      let lines = measure.lines(shown: record, timing)
      #expect(
        lines == [
          "run=5f5e100-68e7780 side=crop gen=1 size=1040x780 part=1 ask=5 arrive=10 shown=14 total=29 kb=3 qp=30 key=1"
        ]
      )
    }
  #endif

  @Test("a new run starts afresh, its clocks unaligned until the first reply on its link")
  func newRun() {
    let measure = ViewerMeasure()
    measure.replied(roundTrip: .milliseconds(5), offset: 0)
    measure.begin()
    measure.arrived(Self.record(capturedAt: 7, encodedAt: 8, at: 9))
    let last = measure.last(at: 9)
    #expect(
      last == "run=7-8 side=viewer span=0 frames=1 keys=0 repairs=0 kb=0 largest=0 skipped=0 dropped=0 unaligned=1 "
        + "clumps=0/0/0/0 transit=0 age=0 queued=0 behind=0 decode=0 present=0 glass=0 rtt=0 input=0 closest=-"
    )
    #expect(measure.last(at: 9) == nil)
  }

  @Test("each line goes on from the last, so a frame shown just after one is counted in the next, a second later")
  func linesGoOn() {
    let measure = ViewerMeasure()
    let ms = Self.millisecond
    measure.begin()
    measure.arrived(Self.record(capturedAt: 1, encodedAt: 2, at: 0))
    #expect(measure.line(at: 1_000 * ms, closest: nil) != nil)
    measure.decoded(began: 1_001 * ms, ended: 1_005 * ms)
    measure.arrived(Self.record(capturedAt: 3, encodedAt: 4, at: 1_010 * ms))
    let next = measure.line(at: 2_000 * ms, closest: nil)
    #expect(next?.contains("span=1000 frames=1") == true)
    #expect(next?.contains("decode=1/4/") == true)
    #expect(measure.line(at: 3_000 * ms, closest: nil) == nil)
  }

  @Test("a line says how close two pictures lately landed, the session's last line too, and none before it is known")
  func closest() {
    let measure = ViewerMeasure()
    let ms = Self.millisecond
    measure.begin()
    measure.arrived(Self.record(capturedAt: 1, encodedAt: 2, at: 0))
    let untold = measure.line(at: 1_000 * ms, closest: nil)
    #expect(untold?.hasSuffix(" closest=-") == true)
    measure.arrived(Self.record(capturedAt: 3, encodedAt: 4, at: 1_010 * ms))
    let told = measure.line(at: 2_000 * ms, closest: 16_666_667)
    #expect(told?.hasSuffix(" closest=16.7") == true)
    measure.arrived(Self.record(capturedAt: 5, encodedAt: 6, at: 2_010 * ms))
    let last = measure.last(at: 2_020 * ms)
    #expect(last?.hasSuffix(" closest=16.7") == true)
  }
}
