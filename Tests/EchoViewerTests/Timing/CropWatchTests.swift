#if DEBUG
  import EchoWire
  import Foundation
  import Testing

  @testable import EchoViewer

  struct CropWatchTests {
    private static let millisecond: UInt64 = 1_000_000

    private static func record(id: UInt32, generation: UInt32, received: UInt64, key: Bool = true) -> FrameRecord {
      guard
        let frame = Frame(
          id: id,
          generation: generation,
          flags: key ? .keyFrame : [],
          qp: 40,
          capturedAt: 1,
          encodedAt: 2,
          parameterSets: key ? [Data([1])] : [],
          units: Data(count: 20_000)
        )
      else {
        fatalError("not a frame")
      }
      return FrameRecord(frame, received: received * millisecond)
    }

    private static func started(_ generation: UInt32) -> StreamStarted {
      StreamStarted(
        generation: generation,
        display: 1,
        width: 1040,
        height: 780,
        region: Region(x: 0, y: 0, width: 30_000, height: 30_000)
      )
    }

    @Test(
      "a new crop is timed from the viewport told, to its start, its first frame and that frame on the screen, once"
    )
    func timed() throws {
      var watch = CropWatch()
      let ms = Self.millisecond
      watch.asked(at: 100 * ms)
      watch.started(Self.started(2), at: 130 * ms)
      let first = Self.record(id: 7, generation: 2, received: 180)
      watch.arrived(first)
      let shown = watch.shown(first, at: 220 * ms)
      let line = try #require(shown)
      #expect(line == "gen=2 size=1040x780 part=1 ask=30 arrive=50 shown=40 total=120 kb=20 qp=40 key=1")
      let next = Self.record(id: 8, generation: 2, received: 200, key: false)
      watch.arrived(next)
      #expect(watch.shown(next, at: 240 * ms) == nil)
    }

    @Test("a first frame that comes before its start is timed from it, and a start no viewport asked for has no ask")
    func early() throws {
      var watch = CropWatch()
      let ms = Self.millisecond
      let first = Self.record(id: 1, generation: 3, received: 50)
      watch.arrived(first)
      watch.started(Self.started(3), at: 60 * ms)
      let shown = watch.shown(first, at: 70 * ms)
      let line = try #require(shown)
      #expect(line.hasPrefix("gen=3 size=1040x780 part=1 ask=- arrive=-10 shown=20 total=-"))
    }
  }
#endif
