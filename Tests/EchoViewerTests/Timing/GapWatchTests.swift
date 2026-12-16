#if DEBUG
  import EchoWire
  import Foundation
  import Testing

  @testable import EchoViewer

  struct GapWatchTests {
    private static let millisecond: UInt64 = 1_000_000

    // A frame of generation 1, captured and encoded at these milliseconds, arrived and presented at these on the same
    // clock.
    private static func shown(
      id: UInt32,
      captured: UInt64,
      encoded: UInt64,
      received: UInt64,
      presented: UInt64,
      generation: UInt32 = 1,
      sharpening: Bool = false
    ) -> (FrameRecord, FrameTiming) {
      let ms = millisecond
      guard
        let frame = Frame(
          id: id,
          generation: generation,
          flags: sharpening ? .sharpening : [],
          qp: 30,
          capturedAt: captured * ms,
          encodedAt: encoded * ms,
          parameterSets: [],
          units: Data(count: 3_000)
        )
      else {
        fatalError("not a frame")
      }
      let record = FrameRecord(frame, received: received * ms)
      return (record, FrameTiming(record, decoded: (received + 5) * ms, presented: presented * ms, offset: 0))
    }

    @Test("pictures shown as often as the screen changed are no gap, nor is a quiet screen's long wait")
    func noGap() {
      var watch = GapWatch()
      let first = Self.shown(id: 1, captured: 0, encoded: 10, received: 20, presented: 30)
      let next = Self.shown(id: 2, captured: 17, encoded: 27, received: 37, presented: 47)
      let quiet = Self.shown(id: 3, captured: 2_017, encoded: 2_027, received: 2_037, presented: 2_047)
      #expect(watch.shown(first.0, first.1) == nil)
      #expect(watch.shown(next.0, next.1) == nil)
      #expect(watch.shown(quiet.0, quiet.1) == nil)
    }

    @Test("a picture held up on the link ends a gap, its lateness split into how much longer each stage took")
    func gap() throws {
      var watch = GapWatch()
      let first = Self.shown(id: 1, captured: 0, encoded: 10, received: 20, presented: 30)
      let late = Self.shown(id: 2, captured: 17, encoded: 27, received: 327, presented: 337)
      #expect(watch.shown(first.0, first.1) == nil)
      watch.arrivedOne()
      watch.skippedOne()
      let shown = watch.shown(late.0, late.1)
      let line = try #require(shown)
      #expect(line.hasPrefix("gen=1 id=2 key=0 qp=30 kb=3 shown=307 source=17 late=290 glass=320 before=30"))
      #expect(line.hasSuffix("mac=0 network=290 decode=0 present=0 arrived=1 skipped=1"))
    }

    @Test("a sharpening step and a new generation's first picture end no gap")
    func notChanges() {
      var watch = GapWatch()
      let first = Self.shown(id: 1, captured: 0, encoded: 10, received: 20, presented: 30)
      let repair = Self.shown(id: 2, captured: 0, encoded: 400, received: 410, presented: 420, sharpening: true)
      let crop = Self.shown(id: 3, captured: 17, encoded: 600, received: 610, presented: 620, generation: 2)
      #expect(watch.shown(first.0, first.1) == nil)
      #expect(watch.shown(repair.0, repair.1) == nil)
      #expect(watch.shown(crop.0, crop.1) == nil)
    }

    @Test("a key frame asked for on a still screen, over the same capture, ends no gap")
    func sameCapture() {
      var watch = GapWatch()
      let first = Self.shown(id: 1, captured: 0, encoded: 10, received: 20, presented: 30)
      let key = Self.shown(id: 2, captured: 0, encoded: 2_010, received: 2_020, presented: 2_030)
      #expect(watch.shown(first.0, first.1) == nil)
      #expect(watch.shown(key.0, key.1) == nil)
    }
  }
#endif
