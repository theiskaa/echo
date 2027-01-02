import EchoWire

/// What the shared Mac sends next, and at what quality: the rules together, as values, so they can be tested without
/// a screen or an encoder. `Picture` asks it and does what it says.
///
/// A new picture goes when the window lets it, at the finest quantizer that fits; while none is waiting, a still
/// picture is sharpened. One encode is out at a time, since a second would only wait inside the encoder.
///
/// A viewer that caps its frames gets new pictures and sharpening steps a gap apart, give or take half a capture
/// interval; a key frame goes at once. The gap is a whole number of capture intervals (two at 30, four at 15), so
/// held to exactly, a step's moment and the capture it waits for would land together and which came first would be
/// chance: in a model of that, 0.9% to 8.1% of the pictures of a steady 60 went 17 or 50 ms after the last at 30
/// instead of 33. With the slack, a capture that comes within half an interval of its gap's end goes as it arrives,
/// and one that comes sooner waits until the capture after it is half an interval overdue, so in motion every second
/// capture goes at 30 and every fourth at 15, and the wait only ever sends the last picture of a change.
struct FrameSchedule {
  /// What to do now.
  enum Step: Equatable {
    /// Encode the newest picture.
    case new(qp: UInt8, key: Bool)
    /// Encode the last picture again, finer.
    case sharpen(qp: UInt8)
    /// Nothing until then, or until something happens when nil.
    case wait(until: UInt64?)
  }

  private let mode: VideoMode
  private var pacer = Pacer()
  private var quality = QualityRule()
  private var sharpening = Sharpening()
  private var cadence = CaptureCadence()
  private var pixels: Int
  private var waiting: Int?
  private var lastNew: UInt64 = 0
  // The time between steps the viewer's cap asks for, and when the last step went.
  private var gap: UInt64 = 0
  private var lastStep: UInt64?
  // The time between two captures; half of it is a capped step's slack.
  private let captureInterval: UInt64
  // When the newest capture waiting came.
  private var arrived: UInt64?
  private var encoding = false
  // The coarse parts the new picture being encoded goes over finer, which it so sharpens.
  private var refining = 0
  private(set) var keyNext = true
  // Nothing of this stream has been sent yet: its first picture is new to the viewer.
  private var startsAfresh = true
  // Kept for the next session, which hasn't said what it shows.
  private var held = false

  /// Whether the picture is kept for a session that hasn't said what it shows: nothing goes to it yet.
  var isHeld: Bool {
    held
  }

  /// The link's rate as it is believed now, in bytes a second.
  var linkRate: Int {
    pacer.link.bytesPerSecond
  }

  /// The rate the viewer received at, once a span or a large frame has been timed, in bytes a second.
  var delivered: Int? {
    pacer.link.delivered
  }

  /// How many times a queue or a full link has cut the rate; it only grows, also as the link is learned afresh.
  var cuts: Int {
    pacer.cuts
  }

  /// How many times a cut forgot what the link delivered long before.
  var forgotten: Int {
    pacer.forgotten
  }

  /// How many times the link was learned afresh.
  var resets: Int {
    pacer.resets
  }

  /// The path's round trip with no queue, once measured.
  var roundTrip: UInt64? {
    pacer.roundTripBase
  }

  /// The round trip a probe usually takes, once measured.
  var usualRoundTrip: UInt64? {
    pacer.roundTripUsual
  }

  /// Bytes sent and not yet acknowledged, leaving out frames now overdue.
  ///
  /// - Parameter now: Host time.
  /// - Returns: The bytes.
  func inFlight(at now: UInt64) -> Int {
    pacer.inFlight(at: now)
  }

  /// The time between two new pictures the viewer's cap asks for, and how far either side of it one may fall; nil
  /// with no cap.
  var spacing: (gap: UInt64, slack: UInt64)? {
    gap > 0 ? (gap, slack) : nil
  }

  // The time a new picture has until the next: as captures come, or as the viewer's cap lets them go.
  private var slot: UInt64 {
    min(max(cadence.slot, gap), CaptureCadence.slowest)
  }

  // How far ahead of its gap a capped step may go, and how long past the next capture's time a waiting one is kept
  // for it.
  private var slack: UInt64 {
    captureInterval / 2
  }

  /// Creates the schedule for a stream.
  ///
  /// - Parameters:
  ///   - pixels: The picture's size in pixels.
  ///   - captureInterval: The time between two captures, in nanoseconds.
  ///   - mode: Whether the encoder can sharpen a still picture by requesting a finer quantizer.
  init(pixels: Int, captureInterval: UInt64, mode: VideoMode = .main444) {
    self.mode = mode
    self.pixels = pixels
    self.captureInterval = captureInterval
  }

  /// Starts over for a new stream: its first frame decodes alone and no frame of the old one counts, but what was
  /// learned of the link and of what frames cost holds, so the new picture starts at the quality the link allows. A
  /// picture kept for the next session stays held, as a start the session before began may end after it was kept: its
  /// first frame waits for that session, which then gets it as a key frame.
  ///
  /// - Parameter pixels: The new picture's size in pixels.
  mutating func restart(pixels: Int) {
    var next = FrameSchedule(pixels: pixels, captureInterval: captureInterval, mode: mode)
    next.pacer = pacer
    next.pacer.restarted()
    next.quality = quality
    next.cadence = cadence
    next.gap = gap
    next.lastStep = lastStep
    next.held = held
    self = next
  }

  /// The picture is kept for the same viewer's next session, on a new link: nothing goes until that session says what
  /// it shows, the frames still out on the old link count no more, what was learned of the link holds, and no cap
  /// holds until the viewer asks again.
  mutating func linkChanged() {
    pacer.linkChanged()
    held = true
    gap = 0
  }

  /// The viewer asks for at most this many new pictures a second: they and sharpening steps go a second over it
  /// apart, give or take half a capture interval. At 60 nothing more is kept, as capture never comes faster.
  ///
  /// - Parameter cap: The most new pictures a second.
  mutating func cap(_ cap: FrameCap) {
    gap = cap == .sixty ? 0 : 1_000_000_000 / UInt64(cap.rawValue)
  }

  /// The session the picture was kept for says what it shows: its first frame is a key frame, as it has none of what
  /// went before, and goes on a still screen too.
  mutating func viewerShows() {
    guard held else {
      return
    }
    held = false
    requestKeyFrame()
  }

  /// One of this Mac's clock probes came back, which times the path to the viewer.
  ///
  /// - Parameters:
  ///   - ns: Its round trip, without the time the viewer held it.
  ///   - oneWay: From when it left, on this Mac's clock, to when it arrived, on the viewer's.
  ///   - at: When it came back.
  mutating func probed(_ ns: UInt64, oneWay: UInt64, at: UInt64) {
    pacer.probed(ns, oneWay: oneWay, at: at)
  }

  /// A newer picture is waiting; what changed adds up until one goes.
  ///
  /// - Parameters:
  ///   - changed: The pixels that changed.
  ///   - at: Host time.
  mutating func captured(changed: Int, at: UInt64) {
    waiting = min(pixels, (waiting ?? 0) + changed)
    arrived = at
    cadence.captured(at: at)
    // A key frame starts nothing: the picture it carries is the same, and sharpening it waits only from its own going
    // coarse, so a connect or a resize shows sharp as soon as the link allows.
    if !keyNext {
      lastNew = at
    }
  }

  /// The next frame must decode alone, and goes even when nothing changed, as on a still screen the viewer would
  /// otherwise wait for something to move.
  mutating func requestKeyFrame() {
    keyNext = true
    waiting = waiting ?? 0
  }

  /// Decides what to do now; a step it returns counts as encoding until
  /// ``encoded(id:bytes:qp:changed:sharpened:key:at:)`` or ``failed(_:changed:)``.
  ///
  /// While a frame waits for the link to take it, nothing is encoded: a frame made now would only wait behind it,
  /// older by the time it left than one made once the link has taken the last, and what changes meanwhile adds up in
  /// the newest capture. A key frame goes past, as it takes the place of any that wait. The picture is woken once the
  /// link has taken the frame. Replayed against a modelled link whose send buffer holds 32 KB, after its rate fell
  /// tenfold frames waited up to 233 ms (p95) to be handed over, four at once, against none waiting with this.
  ///
  /// - Parameters:
  ///   - now: Host time.
  ///   - leaving: How many encoded frames the link hasn't yet taken, waiting or being handed over.
  /// - Returns: The step.
  mutating func next(at now: UInt64, leaving: Int = 0) -> Step {
    guard !encoding, !held, leaving == 0 || keyNext && waiting != nil else {
      return .wait(until: nil)
    }
    let rate = pacer.link.bytesPerSecond
    if let changed = waiting {
      if !keyNext, let due = capped(at: now, arrived: arrived) {
        return .wait(until: due)
      }
      let area = keyNext ? pixels : changed
      // A key frame makes the whole picture anew; a small change may go over coarse parts finer, which it pays for.
      // The Intel encoder chooses its own quantizer. A stable reference lets the pacer learn
      // costs from actual sizes and keeps a viewer from waiting for a finer picture on zoom.
      let qp: UInt8
      let refines: (qp: UInt8, area: Int)?
      if mode == .main420 {
        qp = QualityRule.reference
        refines = nil
      } else if keyNext {
        qp = quality.keyQP(pixels: pixels, bytesPerSecond: rate)
        refines = nil
      } else {
        (qp, refines) = quality.qp(changed: changed, over: sharpening.coarse, bytesPerSecond: rate, slot: slot)
      }
      guard pacer.mayEncode(quality.predicted(changed: area, qp: qp, over: refines), at: now) else {
        return .wait(until: pacer.nextOverdue(after: now))
      }
      refining = refines?.area ?? 0
      encoding = true
      waiting = nil
      arrived = nil
      lastStep = now
      defer { keyNext = false }
      return .new(qp: qp, key: keyNext)
    }
    let still = now > lastNew ? now - lastNew : 0
    // A still picture adds nothing to a queue and finds nothing to probe for: its steps go at what the link carries.
    if let qp = sharpening.next(still: still, now: now, quality: quality, bytesPerSecond: pacer.link.carried),
      let area = sharpening.coarse?.area
    {
      if let due = capped(at: now, arrived: nil) {
        return .wait(until: due)
      }
      if pacer.mayEncode(quality.predicted(changed: area, qp: qp), at: now) {
        encoding = true
        lastStep = now
        return .sharpen(qp: qp)
      }
    }
    return .wait(until: wakeUp(still: still, now: now))
  }

  // When the viewer's cap lets the next step go, if not now: once the gap less the slack has passed since the last
  // step. A new picture whose capture came sooner than that waits on, until the capture after it is the slack overdue,
  // as that one is the picture the gap is for; when it comes, it takes this one's place and goes as it arrives.
  private func capped(at now: UInt64, arrived: UInt64?) -> UInt64? {
    guard gap > 0, let lastStep else {
      return nil
    }
    let earliest = lastStep + gap - slack
    let due = arrived.map { $0 < earliest ? max(earliest, $0 + captureInterval + slack) : earliest } ?? earliest
    return now < due ? due : nil
  }

  /// The encoder made the frame of the last step.
  ///
  /// - Parameters:
  ///   - id: Its ID.
  ///   - bytes: Its size.
  ///   - qp: Its quantizer.
  ///   - changed: The pixels a new picture changed; a sharpening step covers the coarse area.
  ///   - sharpened: Whether it was a sharpening step.
  ///   - key: Whether it decodes alone, and so covers the whole picture.
  ///   - at: When it left.
  mutating func encoded(id: UInt32, bytes: Int, qp: UInt8, changed: Int, sharpened: Bool, key: Bool, at: UInt64) {
    encoding = false
    pacer.sent(id, bytes: bytes, at: at)
    if sharpened {
      quality.learn(bytes: bytes, changed: sharpening.coarse?.area ?? 0, qp: qp)
      // Judged by when it was chosen, and so by the budget it was chosen within, not by when its encode ended.
      sharpening.stepped(to: qp, at: lastStep ?? at, bytesPerSecond: pacer.link.carried)
    } else {
      let area = key ? pixels : changed
      let small = !key && quality.isSmall(changed: changed)
      // A key frame costs more than changes over the same area; it would teach the cost of something else. A picture
      // that went over coarse parts finer covered them too.
      if !key {
        quality.learn(bytes: bytes, changed: min(pixels, area + refining), qp: qp)
      }
      if refining > 0 {
        sharpening.refined(to: qp)
      }
      if mode == .main444 {
        sharpening.sent(qp: qp, area: area, of: pixels, at: at, small: small, first: key && startsAfresh)
      }
      startsAfresh = false
    }
    refining = 0
  }

  /// The encoder dropped the frame of the last step; a new picture waits again, unless a newer one took its place.
  ///
  /// - Parameters:
  ///   - step: The step that failed.
  ///   - changed: What its picture changed.
  mutating func failed(_ step: Step, changed: Int) {
    encoding = false
    refining = 0
    if case .new(_, let key) = step {
      waiting = min(pixels, (waiting ?? 0) + changed)
      keyNext = keyNext || key
    }
  }

  /// A frame never left: it stops counting, and the next frame decodes alone, since the viewer's reference moved on
  /// without it.
  ///
  /// - Parameter id: Its ID.
  mutating func dropped(_ id: UInt32) {
    // As for a key frame asked for: it goes even if the screen is still.
    waiting = waiting ?? 0
    pacer.dropped(id)
    keyNext = true
  }

  /// A frame that never left, as a key frame took its place while it waited for the link: it stops counting, and
  /// asks for nothing, as the key frame is what the viewer goes on from.
  ///
  /// - Parameter id: Its ID.
  mutating func superseded(_ id: UInt32) {
    pacer.dropped(id)
  }

  /// The link took a frame only after a wait: its own queue is full.
  ///
  /// - Parameter at: When, in host time.
  mutating func blocked(at: UInt64) {
    pacer.blocked(at: at)
  }

  /// Side bytes left on the link beside the frames, which count in what it delivers.
  ///
  /// - Parameters:
  ///   - bytes: How many.
  ///   - at: When they left, in host time.
  mutating func sideSent(_ bytes: Int, at: UInt64) {
    pacer.sideSent(bytes, at: at)
  }

  /// The viewer received a frame.
  ///
  /// - Parameters:
  ///   - id: Its ID.
  ///   - received: When, on the viewer's clock.
  ///   - at: When the acknowledgement arrived here.
  /// - Returns: Since when the link had been stalled, when this ends a stall.
  @discardableResult
  mutating func acknowledged(_ id: UInt32, received: UInt64, at: UInt64) -> UInt64? {
    pacer.acknowledged(id, received: received, at: at)
  }

  // The earliest moment the answer can change without anything happening: a frame turning overdue, or the picture
  // having been still long enough to sharpen.
  private func wakeUp(still: UInt64, now: UInt64) -> UInt64? {
    var moments = [pacer.nextOverdue(after: now)].compactMap { $0 }
    if sharpening.coarse != nil {
      if still < Sharpening.stillFor {
        moments.append(now + Sharpening.stillFor - still)
      }
      let long = sharpening.coarseAt + Sharpening.longStill
      if now < long {
        moments.append(long)
      }
    }
    return moments.min()
  }
}
