#if DEBUG
  /// Finds the gaps in what reached the screen that the shared Mac's screen didn't make, and says where each one's time
  /// went, for a debug build's log. Two new pictures shown in a row are a gap when they reached the screen at least
  /// ``longest`` apart while their captures were at least ``late`` closer together: the screen there kept changing and
  /// this one didn't. A picture's glass time is its capture's to its showing, so the gap past the captures' own is the
  /// growth of the later picture's glass time over the earlier one's, and that growth splits exactly into the growth of
  /// each stage on its way: the Mac's capture to encoded, the link, the wait and decode here, the present. A sharpening
  /// step shows no new picture and a new generation starts again, as the crop's own line times a change of crop.
  struct GapWatch {
    /// Two new pictures shown at least this far apart can be a gap: six refreshes at 60 Hz.
    static let longest: UInt64 = 100_000_000
    /// The part of a gap the captures didn't make, at least.
    static let late: UInt64 = 50_000_000

    // The last new picture shown: its generation, its times, and the frames that arrived and were left undrawn since.
    private var last: (generation: UInt32, captured: UInt64, timing: FrameTiming)?
    private var arrived = 0
    private var skipped = 0

    /// A frame arrived.
    mutating func arrivedOne() {
      arrived += 1
    }

    /// A frame was decoded and not drawn, as newer ones waited.
    mutating func skippedOne() {
      skipped += 1
    }

    /// A frame reached the screen.
    ///
    /// - Parameters:
    ///   - record: The frame.
    ///   - timing: Where its time went.
    /// - Returns: The gap's fields, when it ends one.
    mutating func shown(_ record: FrameRecord, _ timing: FrameTiming) -> String? {
      guard !record.sharpening else {
        return nil
      }
      defer {
        last = (record.generation, record.capturedAt, timing)
        arrived = 0
        skipped = 0
      }
      guard let last, last.generation == record.generation else {
        return nil
      }
      let shown = Self.span(last.timing.presentedAt, timing.presentedAt)
      let source = Self.span(last.captured, record.capturedAt)
      // A key frame asked for on a still screen goes over the same capture: the screen waited on nothing.
      guard source > 0, shown >= Self.longest, shown >= source + Self.late else {
        return nil
      }
      let before = last.timing
      let growth =
        "mac=\(Self.growth(before.encode, timing.encode)) network=\(Self.growth(before.network, timing.network)) "
        + "decode=\(Self.growth(before.decode, timing.decode)) present=\(Self.growth(before.present, timing.present))"
      let frame =
        "gen=\(record.generation) id=\(record.id) key=\(record.isKey ? 1 : 0) qp=\(record.qp) "
        + "kb=\(record.bytes / 1_000)"
      let times =
        "shown=\(Self.milliseconds(shown)) source=\(Self.milliseconds(source)) "
        + "late=\(Self.milliseconds(shown - min(shown, source))) glass=\(Self.milliseconds(timing.glass)) "
        + "before=\(Self.milliseconds(before.glass))"
      return "\(frame) \(times) \(growth) arrived=\(arrived) skipped=\(skipped)"
    }

    private static func span(_ from: UInt64, _ to: UInt64) -> UInt64 {
      to > from ? to - from : 0
    }

    private static func milliseconds(_ ns: UInt64) -> String {
      String(ns / 1_000_000)
    }

    private static func milliseconds(_ duration: Duration) -> String {
      String(Int64(duration / .milliseconds(1)))
    }

    // How much longer a stage took for this frame than for the last shown, in whole milliseconds, signed.
    private static func growth(_ before: Duration, _ now: Duration) -> String {
      String(Int64((now - before) / .milliseconds(1)))
    }
  }
#endif
