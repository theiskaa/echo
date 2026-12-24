import EchoLink
import EchoWire
import Synchronization

/// What the frames of one session went through on this device, a second at a time, for the log: each frame's transit
/// from the end of its encode on the shared Mac to its arrival here and its age as it arrived, its wait in the queue to
/// the decoder and how many waited behind it, the decode, and for those drawn the time to the screen and the whole way
/// from the shared Mac's screen to this one's; besides, the clock probes' round trips, the age of the input this device
/// sent, and how close together two pictures lately landed (`closest`), as ``PresentPacing`` believes it: the screen's
/// refresh, or a multiple of it where the pictures came no oftener. Each stage is a ``Spread``, so a script adds the
/// lines of a run up and reads its median and p95 from every frame. A debug build also logs each gap in what reached
/// the screen that the shared Mac's screen didn't make (``GapWatch``) and each new picture's way to the screen
/// (``CropWatch``).
///
/// A run is named by the session's first frame (``RunName``), which the shared Mac names its own log's run by, so the
/// two logs of one run are joined without anything more on the wire. Times across the two clocks wait for the
/// first clock reply; frames before it count as unaligned. A class: the session's tasks share it.
final class ViewerMeasure: Sendable {
  private static let every: UInt64 = 1_000_000_000
  private static let kilobyte = 1_000

  private struct Counts {
    var run: String?
    var since: UInt64?
    var offset: Int64?
    var frames = 0
    var keys = 0
    var repairs = 0
    var bytes = 0
    var largest = 0
    var unaligned = 0
    var skipped = 0
    var dropped = 0
    var droppedBefore = 0
    var transit = Spread(.time)
    var age = Spread(.time)
    var queued = Spread(.time)
    var behind = Spread(.whole)
    var decode = Spread(.time)
    var present = Spread(.time)
    var glass = Spread(.time)
    var roundTrip = Spread(.time)
    // From input being queued here to its going on the link.
    var input = Spread(.time)
    // The last told, so the line as the session ends says it too.
    var closest: UInt64?
    #if DEBUG
      // Gaps and new pictures, followed across lines.
      var gaps = GapWatch()
      var crops = CropWatch()
    #endif
    // How frames clumped as they arrived; a clump still arriving counts in the next line.
    var clumps = Clumps()
  }

  private let counts = Mutex(Counts())

  /// Starts a new run, as a new session's lanes open: every count starts over, and the clocks count as unaligned until
  /// the first reply on the new link.
  func begin() {
    counts.withLock { $0 = Counts() }
  }

  /// A clock reply came back.
  ///
  /// - Parameters:
  ///   - roundTrip: Its round trip, without the time the shared Mac held it.
  ///   - offset: How far the shared Mac's clock is ahead of this one's, as now best known.
  func replied(roundTrip: Duration, offset: Int64?) {
    let nanoseconds = UInt64(max(0, roundTrip / .nanoseconds(1)))
    counts.withLock { counts in
      counts.offset = offset
      counts.roundTrip.add(nanoseconds)
    }
  }

  /// A frame arrived.
  ///
  /// - Parameter record: What is kept of it, with when it arrived on this device's clock.
  func arrived(_ record: FrameRecord) {
    counts.withLock { counts in
      #if DEBUG
        counts.gaps.arrivedOne()
        counts.crops.arrived(record)
      #endif
      counts.run = counts.run ?? RunName.of(capturedAt: record.capturedAt, encodedAt: record.encodedAt)
      counts.since = counts.since ?? record.received
      counts.frames += 1
      counts.keys += record.isKey ? 1 : 0
      counts.repairs += record.sharpening ? 1 : 0
      counts.bytes += record.bytes
      counts.largest = max(counts.largest, record.bytes)
      counts.clumps.add(at: record.received)
      guard let offset = counts.offset else {
        counts.unaligned += 1
        return
      }
      counts.transit.add(Self.span(from: record.encodedAt, shifted: offset, to: record.received))
      counts.age.add(Self.span(from: record.capturedAt, shifted: offset, to: record.received))
    }
  }

  /// A frame's decode began, after its wait in the queue.
  ///
  /// - Parameters:
  ///   - received: When it arrived.
  ///   - began: When its decode began.
  ///   - waiting: How many frames waited behind it.
  ///   - drawn: Whether it is drawn, not skipped for newer ones waiting.
  ///   - dropped: How many frames waiting to be decoded a key frame took the place of, so far.
  func decoding(received: UInt64, began: UInt64, waiting: Int, drawn: Bool, dropped: Int = 0) {
    counts.withLock { counts in
      counts.dropped = dropped
      counts.queued.add(began > received ? began - received : 0)
      counts.behind.add(UInt64(waiting))
      counts.skipped += drawn ? 0 : 1
      #if DEBUG
        if !drawn {
          counts.gaps.skippedOne()
        }
      #endif
    }
  }

  /// A frame was decoded, and handed to the screen if it is drawn.
  ///
  /// - Parameters:
  ///   - began: When its decode began.
  ///   - ended: When it was done.
  func decoded(began: UInt64, ended: UInt64) {
    counts.withLock { $0.decode.add(ended > began ? ended - began : 0) }
  }

  /// A frame reached the screen.
  ///
  /// - Parameter timing: Where its time went.
  func presented(_ timing: FrameTiming) {
    counts.withLock { counts in
      counts.present.add(UInt64(max(0, timing.present / .nanoseconds(1))))
      counts.glass.add(UInt64(max(0, timing.glass / .nanoseconds(1))))
    }
  }

  #if DEBUG
    /// The lines a frame that reached the screen ends, of a gap or of a new picture's way to the screen, for a debug
    /// build's log.
    ///
    /// - Parameters:
    ///   - record: The frame.
    ///   - timing: Where its time went.
    /// - Returns: The lines.
    func lines(shown record: FrameRecord, _ timing: FrameTiming) -> [String] {
      counts.withLock { counts in
        let run = counts.run ?? "-"
        let gap = counts.gaps.shown(record, timing)
        let crop = counts.crops.shown(record, at: timing.presentedAt)
        return [gap.map { "run=\(run) side=gap \($0)" }, crop.map { "run=\(run) side=crop \($0)" }]
          .compactMap { $0 }
      }
    }

    /// A viewport was told to the shared Mac.
    ///
    /// - Parameter now: Host time.
    func asked(at now: UInt64) {
      counts.withLock { $0.crops.asked(at: now) }
    }

    /// The shared Mac started a picture.
    ///
    /// - Parameters:
    ///   - started: What it started.
    ///   - now: Host time.
    func started(_ started: StreamStarted, at now: UInt64) {
      counts.withLock { $0.crops.started(started, at: now) }
    }
  #endif

  /// Input went on the link.
  ///
  /// - Parameter age: How long it waited here since it was queued.
  func inputSent(age: UInt64) {
    counts.withLock { $0.input.add(age) }
  }

  /// The line for the second just ended, once a second has passed since the last line or, after a still spell, its
  /// first frame; nil until then, and while nothing came.
  ///
  /// - Parameters:
  ///   - now: Host time.
  ///   - closest: The shortest recent gap between two landings, in nanoseconds (``Playback/closest``); nil for none
  ///     learned yet, or none within the range the pacing takes for a refresh, which the line says as "-".
  /// - Returns: The line, after which the counts start over.
  func line(at now: UInt64, closest: UInt64?) -> String? {
    counts.withLock { counts in
      counts.closest = closest
      guard let since = counts.since, now >= since + Self.every else {
        return nil
      }
      return Self.take(&counts, at: now)
    }
  }

  /// The line for what was counted since the last, however short, as the session ends; nil when nothing was.
  ///
  /// - Parameter now: Host time.
  /// - Returns: The line.
  func last(at now: UInt64) -> String? {
    counts.withLock { Self.take(&$0, at: now) }
  }

  private static func take(_ counts: inout Counts, at now: UInt64) -> String? {
    guard let run = counts.run, let since = counts.since, counts.frames > 0 || counts.present.count > 0 else {
      return nil
    }
    let span = (now - min(now, since)) / 1_000_000
    let tally =
      "frames=\(counts.frames) keys=\(counts.keys) repairs=\(counts.repairs) kb=\(counts.bytes / kilobyte) "
      + "largest=\(counts.largest / kilobyte) skipped=\(counts.skipped) dropped=\(counts.dropped - counts.droppedBefore) "
      + "unaligned=\(counts.unaligned) clumps=\(counts.clumps.take())"
    let stages =
      "transit=\(counts.transit.line) age=\(counts.age.line) queued=\(counts.queued.line) "
      + "behind=\(counts.behind.line) decode=\(counts.decode.line) present=\(counts.present.line) "
      + "glass=\(counts.glass.line) rtt=\(counts.roundTrip.line) input=\(counts.input.line) "
      + "closest=\(milliseconds(counts.closest))"
    let kept = (offset: counts.offset, dropped: counts.dropped, clumps: counts.clumps, closest: counts.closest)
    #if DEBUG
      let watches = (gaps: counts.gaps, crops: counts.crops)
    #endif
    counts = Counts()
    counts.clumps = kept.clumps
    #if DEBUG
      counts.gaps = watches.gaps
      counts.crops = watches.crops
    #endif
    counts.run = run
    // The next line goes on from this one, so a frame shown after it is counted, and lines stay a second long.
    counts.since = now
    counts.offset = kept.offset
    counts.closest = kept.closest
    counts.dropped = kept.dropped
    counts.droppedBefore = kept.dropped
    return "run=\(run) side=viewer span=\(span) \(tally) \(stages)"
  }

  // To a tenth, which tells one refresh at 120 Hz (8.3), 100 (10.0) and 60 (16.7) apart; two at 120 Hz read as one at
  // 60.
  private static func milliseconds(_ ns: UInt64?) -> String {
    ns.map { ns in
      let tenths = (ns + 50_000) / 100_000
      return "\(tenths / 10).\(tenths % 10)"
    } ?? "-"
  }

  // From a time on the shared Mac's clock to a later one on this device's; none when the clocks' small error makes it
  // negative.
  private static func span(from there: UInt64, shifted offset: Int64, to here: UInt64) -> UInt64 {
    let from = Int64(bitPattern: there) &- offset
    return UInt64(max(0, Int64(bitPattern: here) &- from))
  }
}
