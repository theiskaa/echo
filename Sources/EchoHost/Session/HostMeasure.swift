import EchoLink

/// What the frames of one session went through on this Mac, a second at a time, for the log: how long each waited from
/// its capture to its encode, the encode, the wait in the queue to the link and the handing over, its age as the link
/// took it, how many still waited behind it, its quantizer, and what the schedule believed of the link meanwhile. Each
/// stage is a ``Spread``, so a script adds the lines of a run up and reads its median and p95 from every frame.
///
/// A run is named by the session's first frame (``RunName``), which the viewer reads from the same frame, so the two
/// logs of one run are joined without anything more on the wire; a new session, as after a handover, is a new run.
struct HostMeasure {
  private static let every: UInt64 = 1_000_000_000
  private static let kilobyte = 1_000

  /// The run's name, once its first frame has left.
  private(set) var run: String?
  private var since: UInt64?
  private var frames = 0
  private var keys = 0
  private var repairs = 0
  private var bytes = 0
  private var largest = 0
  private var held = Spread(.time)
  private var encode = Spread(.time)
  private var wait = Spread(.time)
  private var handover = Spread(.time)
  private var age = Spread(.time)
  private var behind = Spread(.whole)
  private var quantizers = Spread(.whole)
  private var first: FrameNotes?
  private var last: FrameNotes?
  // The last frame's notes of the line before.
  private var previous: FrameNotes?
  private var slowest = Int.max
  private var fastest = 0
  private var inFlight = 0
  // How many frames waiting for the link a key frame took the place of, so far, and as the last line was made.
  private var dropped = 0
  private var droppedBefore = 0
  // How frames clumped as they left; a clump still leaving counts in the next line.
  private var clumps = Clumps()

  /// A frame the link took.
  ///
  /// - Parameters:
  ///   - frame: The frame, with what the picture knew as it went.
  ///   - handing: When handing it to the link began.
  ///   - handed: When the link took it.
  ///   - waiting: How many frames still waited behind it as it was taken.
  ///   - dropped: How many frames waiting for the link a key frame took the place of, so far.
  mutating func left(_ frame: EncodedFrame, handing: UInt64, handed: UInt64, waiting: Int, dropped: Int = 0) {
    self.dropped = dropped
    let notes = frame.notes
    run = run ?? RunName.of(capturedAt: frame.capturedAt, encodedAt: frame.encodedAt)
    since = since ?? handing
    frames += 1
    keys += frame.isKey ? 1 : 0
    repairs += frame.isSharpening ? 1 : 0
    bytes += frame.bytes
    largest = max(largest, frame.bytes)
    held.add(Self.span(frame.capturedAt, notes.encodeStarted))
    encode.add(Self.span(notes.encodeStarted, frame.encodedAt))
    wait.add(Self.span(frame.encodedAt, handing))
    handover.add(Self.span(handing, handed))
    age.add(Self.span(frame.capturedAt, handed))
    behind.add(UInt64(waiting))
    quantizers.add(UInt64(frame.qp))
    clumps.add(at: handing)
    first = first ?? notes
    last = notes
    slowest = min(slowest, notes.rate)
    fastest = max(fastest, notes.rate)
    inFlight = max(inFlight, notes.inFlight)
  }

  /// The line for the second just ended, once a second has passed since its first frame; nil until then.
  ///
  /// - Parameter now: Host time.
  /// - Returns: The line, after which the counts start over.
  mutating func line(at now: UInt64) -> String? {
    guard let since, now >= since + Self.every else {
      return nil
    }
    return take(at: now)
  }

  /// The line for what was counted since the last, however short, as the session ends; nil when nothing was.
  ///
  /// - Parameter now: Host time.
  /// - Returns: The line.
  mutating func last(at now: UInt64) -> String? {
    take(at: now)
  }

  private mutating func take(at now: UInt64) -> String? {
    guard let run, let since, let first, let last else {
      return nil
    }
    let span = (now - min(now, since)) / 1_000_000
    // Counted from the last frame of the line before, so nothing between two lines goes uncounted.
    let base = previous ?? first
    // Resets come between sessions, as the picture is kept for the next: the picture's own count, not this line's.
    let cuts = "cuts=\(last.cuts - base.cuts) forgot=\(last.forgotten - base.forgotten) resets=\(last.resets)"
    let delivered = last.delivered.map { "\($0 / Self.kilobyte)" } ?? "-"
    let trips = "base=\(Self.milliseconds(last.roundTrip)) usual=\(Self.milliseconds(last.usualRoundTrip))"
    let link =
      "rate=\(slowest / Self.kilobyte)-\(fastest / Self.kilobyte) delivered=\(delivered) \(cuts) \(trips) "
      + "flight=\(inFlight / Self.kilobyte)"
    let counts =
      "frames=\(frames) keys=\(keys) repairs=\(repairs) kb=\(bytes / Self.kilobyte) "
      + "largest=\(largest / Self.kilobyte) dropped=\(dropped - droppedBefore) "
      + "captures=\(last.captures - base.captures) clumps=\(clumps.take())"
    let stages =
      "held=\(held.line) encode=\(encode.line) wait=\(wait.line) handing=\(handover.line) age=\(age.line) "
      + "behind=\(behind.line) qp=\(quantizers.line)"
    let line = "run=\(run) side=mac span=\(span) size=\(last.width)x\(last.height) \(counts) \(stages) \(link)"
    clear()
    return line
  }

  private mutating func clear() {
    droppedBefore = dropped
    since = nil
    frames = 0
    keys = 0
    repairs = 0
    bytes = 0
    largest = 0
    held.clear()
    encode.clear()
    wait.clear()
    handover.clear()
    age.clear()
    behind.clear()
    quantizers.clear()
    previous = last
    first = nil
    last = nil
    slowest = .max
    fastest = 0
    inFlight = 0
  }

  // From one host time to a later one; none when the clocks' order is off.
  private static func span(_ from: UInt64, _ to: UInt64) -> UInt64 {
    to > from ? to - from : 0
  }

  private static func milliseconds(_ ns: UInt64?) -> String {
    ns.map { "\($0 / 1_000_000)" } ?? "-"
  }
}
