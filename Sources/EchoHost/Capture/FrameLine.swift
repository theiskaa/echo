import EchoWire

/// What the frame path holds between a capture and its frame, and what it does next: the newest capture, the picture
/// last sent, the converter and the encoder of the stream's size, and the schedule that decides what goes. `Picture`
/// keeps it on the capture queue and carries out each step it gives. Only the newest capture is kept, and a picture
/// moves as the buffer it came in.
struct FrameLine {
  /// What to do now.
  enum Step {
    /// Encode this picture as the request says, for this step of the schedule.
    case encode(Captured, with: Streaming.Encode, as: EncodeRequest, for: FrameSchedule.Step)
    /// Nothing until then, or until something happens when nil.
    case wait(until: UInt64?)
  }

  /// What became of an encode.
  enum Outcome {
    /// It is of a stream since stopped, replaced or resized: it goes nowhere, and nothing follows from it.
    case stale
    /// The encoder dropped it; after enough drops in a row the encoder is to be made again.
    case dropped(remake: Bool)
    /// It was begun before the picture was kept for a new session, which couldn't decode it: it goes nowhere.
    case heldBack
    /// It goes to the viewer.
    case sent(EncodedFrame)
  }

  // Encoder failures in a row before it is made again: one can be a busy moment, three means the session broke. Not
  // measured: how many drops in a row a busy moment brings.
  static let failuresBeforeRemake = 3
  // New encoders made in a row with no frame from any before the picture stops: one that encodes nothing however often
  // it is made again would otherwise retry forever, even on a still screen.
  static let remakesBeforeStop = 2
  // How soon a picture that couldn't be converted is tried again: about three frames at 60 Hz, as a conversion fails
  // only while its buffer pool is spent, which frees as the frames before it go. The one encode out holds its buffer
  // until it ends: a median 12.3 ms (p95 12.4) at 3024×1964 and 15.4 ms (p95 15.5) at 3456×2234 on an M5 Pro with
  // macOS 27.0.1, 23–25 ms on an M1 Pro, where only a key frame, 61–64 ms, takes longer and is tried for again. Not
  // measured: whether a spent pool is the only way a conversion fails, as the pool has no limit to spend on demand.
  static let retryAfter: UInt64 = 50_000_000

  /// The rules for what goes next and at what quality.
  var schedule = FrameSchedule(pixels: 0, captureInterval: ScreenStream.interval)
  /// The stream's size, which a capture must have to count.
  private(set) var size: StreamSize?
  /// Which run of frames this is: a new one for each stream and each size, so nothing of the one before goes out.
  private(set) var generation: UInt32 = 0
  private var converter: Streaming.Convert?
  private var encoder: Streaming.Encode?
  private var newest: Captured?
  private var retry: Captured?
  private var last: Captured?
  private var ids: UInt32 = 0
  private var failures = 0
  private var remakes = 0
  // Kept for a new session since an encode was still out: until a key frame comes, what it brings is of the picture
  // before and goes nowhere, as the new viewer couldn't decode it.
  private var awaitingKey = false
  private var tally = PictureTally()
  // How evenly the new pictures of a viewer that caps its frames went, for the log.
  private var spacing = SpacingTally()

  /// Whether frames go now at this size: the same size asked for again then needs no new encoder.
  ///
  /// - Parameter size: The size asked for.
  /// - Returns: Whether an encoder of that size is running.
  func runs(at size: StreamSize) -> Bool {
    self.size == size && encoder != nil
  }

  /// A new generation: nothing captured, waiting, due or being encoded for the old one goes out, and nothing is
  /// scheduled until ``run(with:)`` gives an encoder.
  mutating func forget() {
    generation &+= 1
    schedule.restart(pixels: 0)
    encoder = nil
    converter = nil
    newest = nil
    retry = nil
    last = nil
  }

  /// A stream of this size is about to start or to change to it: a capture at this size that comes meanwhile is kept,
  /// and one at another size dropped.
  ///
  /// - Parameters:
  ///   - size: The size.
  ///   - converter: A converter of that size.
  mutating func prepare(_ size: StreamSize, converter: @escaping Streaming.Convert) {
    schedule.restart(pixels: size.width * size.height)
    self.converter = converter
    self.size = size
  }

  /// The stream runs with what it must leave out left out: frames go from now.
  ///
  /// - Parameter encoder: An encoder of the stream's size.
  mutating func run(with encoder: @escaping Streaming.Encode) {
    self.encoder = encoder
    failures = 0
    remakes = 0
  }

  /// The picture is kept for the same viewer's next session: nothing goes until that session says what it shows, and
  /// then nothing but a key frame.
  mutating func kept() {
    schedule.linkChanged()
    awaitingKey = true
  }

  /// A capture arrived. One that changed nothing is not a new picture: it neither goes nor restarts the wait to
  /// sharpen. A capture not yet sent is replaced by this one, and what changed in both counts once.
  ///
  /// - Parameters:
  ///   - held: The capture.
  ///   - now: Host time.
  /// - Returns: Whether it is a new picture.
  mutating func arrived(_ held: Captured, at now: UInt64) -> Bool {
    guard held.changed.pixels > 0 || schedule.keyNext else {
      return false
    }
    tally.captured()
    let merged = newest.map { $0.changed.union(held.changed) } ?? held.changed
    let added = merged.pixels - (newest?.changed.pixels ?? 0)
    newest = Captured(picture: held.picture, at: held.at, changed: merged)
    schedule.captured(changed: added, at: now)
    return true
  }

  /// Decides what to do now. With no encoder there is no picture, halted or between streams, and nothing to do.
  ///
  /// - Parameters:
  ///   - now: Host time.
  ///   - leaving: How many encoded frames the link hasn't yet taken, waiting or being handed over.
  /// - Returns: The step.
  mutating func next(at now: UInt64, leaving: Int = 0) -> Step {
    guard let encoder else {
      return .wait(until: nil)
    }
    let step = schedule.next(at: now, leaving: leaving)
    switch step {
    case .new(let qp, let key):
      guard let picture = takeNew() else {
        // What changed still has to go. A capture that couldn't be converted is tried again shortly, as a still screen
        // brings no new one; with none held, the next capture brings it, as a key frame goes even unchanged.
        let held = newest
        schedule.failed(step, changed: held?.changed.pixels ?? 0)
        return .wait(until: held == nil ? nil : now + Self.retryAfter)
      }
      return .encode(picture, with: encoder, as: request(picture, qp: qp, key: key, sharpening: false), for: step)
    case .sharpen(let qp):
      guard let last else {
        schedule.failed(step, changed: 0)
        return .wait(until: nil)
      }
      return .encode(last, with: encoder, as: request(last, qp: qp, key: false, sharpening: true), for: step)
    case .wait(let until):
      return .wait(until: until)
    }
  }

  // The newest capture, converted; else, when none came, the picture of an encode that failed, or the last picture
  // sent, for a key frame asked for while the screen is still. A capture that couldn't be converted is no picture:
  // the old one never goes in its place.
  private mutating func takeNew() -> Captured? {
    if let newest {
      guard let converter, let converted = converter(newest.picture) else {
        return nil
      }
      self.newest = nil
      retry = nil
      return Captured(picture: converted, at: newest.at, changed: newest.changed)
    }
    defer { retry = nil }
    return retry ?? last
  }

  private mutating func request(_ held: Captured, qp: UInt8, key: Bool, sharpening: Bool) -> EncodeRequest {
    ids &+= 1
    return EncodeRequest(
      id: ids,
      generation: generation,
      capturedAt: held.at,
      qp: qp,
      key: key,
      sharpening: sharpening
    )
  }

  /// The encoder answered.
  ///
  /// - Parameters:
  ///   - frame: The frame, or nil when the encoder dropped it.
  ///   - request: What was asked.
  ///   - held: The picture it was asked of.
  ///   - step: The schedule's step it was for.
  /// - Returns: What became of it.
  mutating func encoded(
    _ frame: EncodedFrame?,
    as request: EncodeRequest,
    of held: Captured,
    for step: FrameSchedule.Step
  ) -> Outcome {
    guard request.generation == generation else {
      return .stale
    }
    guard let frame else {
      if !request.sharpening, newest == nil {
        retry = held
      }
      schedule.failed(step, changed: held.changed.pixels)
      failures += 1
      return .dropped(remake: failures >= Self.failuresBeforeRemake)
    }
    failures = 0
    remakes = 0
    // An encode begun before the picture was kept: of no use to the viewer it is now for, which has no frame before.
    // Its picture is still the newest the screen showed, so the key frame that viewer gets is made of it, unless a
    // newer capture came.
    if awaitingKey {
      guard frame.isKey else {
        if !request.sharpening, newest == nil {
          retry = held
        }
        schedule.failed(step, changed: 0)
        return .heldBack
      }
      awaitingKey = false
    }
    if !request.sharpening {
      last = held
    }
    schedule.encoded(
      id: frame.id,
      bytes: frame.bytes,
      qp: frame.qp,
      changed: held.changed.pixels,
      sharpened: request.sharpening,
      key: frame.isKey,
      at: frame.encodedAt
    )
    return .sent(frame)
  }

  /// A new encoder takes the place of one that kept failing; its first frame decodes alone.
  ///
  /// - Parameter make: Makes an encoder of a size.
  /// - Returns: False when none could be made, or those made of late brought no frame, and there is no picture.
  mutating func remakeEncoder(_ make: (StreamSize) -> Streaming.Encode?) -> Bool {
    failures = 0
    remakes += 1
    schedule.requestKeyFrame()
    guard remakes <= Self.remakesBeforeStop, let size, let encoder = make(size) else {
      return false
    }
    self.encoder = encoder
    return true
  }

  /// What the picture knows as a frame goes, for the log of how it fared.
  ///
  /// - Parameters:
  ///   - started: When its encode began.
  ///   - now: Host time.
  /// - Returns: The notes.
  func notes(started: UInt64, at now: UInt64) -> FrameNotes {
    FrameNotes(
      encodeStarted: started,
      width: size?.width ?? 0,
      height: size?.height ?? 0,
      rate: schedule.linkRate,
      delivered: schedule.delivered,
      cuts: schedule.cuts,
      forgotten: schedule.forgotten,
      resets: schedule.resets,
      roundTrip: schedule.roundTrip,
      usualRoundTrip: schedule.usualRoundTrip,
      inFlight: schedule.inFlight(at: now)
    )
  }

  /// Counts a frame sent, for the log.
  ///
  /// - Parameters:
  ///   - frame: The frame.
  ///   - request: What was asked of the encoder.
  ///   - started: When its encode began.
  /// - Returns: The line for the second before this frame, once a second has passed, and the line for how evenly a
  ///   capped viewer's new pictures went that second.
  mutating func tallied(
    _ frame: EncodedFrame,
    as request: EncodeRequest,
    started: UInt64
  ) -> (sent: String?, spacing: String?) {
    // The second before this frame first: after a still spell it may have ended long before this frame came.
    let sent = tally.line(
      at: frame.encodedAt,
      rate: schedule.linkRate,
      delivered: schedule.delivered,
      cuts: schedule.cuts,
      roundTrip: schedule.roundTrip,
      usual: schedule.usualRoundTrip,
      size: size.map { "\($0.width)×\($0.height)" } ?? "-"
    )
    tally.sent(
      bytes: frame.bytes,
      qp: frame.qp,
      sharpening: request.sharpening,
      encoding: frame.encodedAt > started ? frame.encodedAt - started : 0,
      at: frame.encodedAt
    )
    guard !request.sharpening else {
      return (sent, nil)
    }
    // While the viewer caps its frames, how evenly its new pictures went is logged a second at a time, the second
    // before this picture first; with no cap nothing is kept, and nothing is logged.
    guard let expected = schedule.spacing else {
      spacing = SpacingTally()
      return (sent, nil)
    }
    let spaced = spacing.line(at: frame.encodedAt)
    spacing.sent(
      capturedAt: request.capturedAt,
      key: frame.isKey,
      at: frame.encodedAt,
      gap: expected.gap,
      slack: expected.slack
    )
    return (sent, spaced)
  }
}
