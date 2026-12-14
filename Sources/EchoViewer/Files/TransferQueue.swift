import EchoLink
import EchoWire

/// Where a visit's transfers stand: the drop a link cut, those waiting their turn, the card of the one under way, and
/// each paste's hold. Every change is a step here that says what is left to do outside it, so the rules are kept in
/// one place and ``Transfers`` only carries them out.
struct TransferQueue {
  /// Something to call once the step is taken: the loop's wake-up, or the sender's cancel.
  typealias Hook = @Sendable () -> Void

  /// What the person's cancel does.
  enum Cancel {
    /// The drop waiting for the connection ends; its other half is told to be thrown away on the next session.
    case waiting(TransferJob)
    /// The transfer under way is cancelled, and its sender told, if it can be yet.
    case underWay(Hook?)
    /// Nothing changes: nothing is under way, or cancelling no longer changes anything.
    case nothing
  }

  // Progress is reported each whole percent, not each piece.
  private static let percent: UInt64 = 100

  // A drop the link cut, which goes before those waiting once a session serves again.
  private var paused: TransferJob?
  private var waiting: [TransferJob] = []
  private var current: TransferReport?
  private var wake: Hook?
  private var cancel: Hook?
  /// The bytes of files the transfer under way handed to the link so far.
  private(set) var handed: UInt64 = 0
  // When the transfer's sending was over, if the other Mac was then given time to end its side: on the continuous
  // clock, as the side pace times a transfer from its own start on it for the log, and on nothing else.
  private var over: ContinuousClock.Instant?
  // Each paste's hold until its transfer ends, with where the paste waiting on it hears how it ended, by the paste's
  // number; the last number given, and the one under way.
  private var holds: [Int: (hold: PasteHold, told: @Sendable (PasteHold.Step?) -> Void)] = [:]
  private var pastes = 0
  private var holding: Int?
  private(set) var serving = false
  // The visit is over: nothing waits from now.
  private var visitOver = false
  // The offer of a drop cancelled while it waited for the connection, whose other half is told on the next session.
  private var cancelledOffer: FileOffer?

  /// Whether the person cancelled the transfer under way.
  private(set) var isCancelled = false

  /// The stage of the card as last shown, which the sender's progress moves on.
  var stage: TransferReport.Stage? {
    current?.stage
  }

  /// What the transfer under way handed to the link so far, and when its sending was over, for the side pace's log.
  ///
  /// - Parameter now: The time now on the continuous clock, taken as when it was over if the other Mac was never
  ///   given time to end its side.
  /// - Returns: The bytes handed, and when the sending was over.
  func sending(now: ContinuousClock.Instant) -> (handed: UInt64, over: ContinuousClock.Instant) {
    (handed, over ?? now)
  }

  /// A drop or paste joins those waiting. A paste made while no session serves would land late, over whatever was
  /// copied there since, so it isn't taken, and nothing is once the visit is over.
  ///
  /// - Parameter drop: What was dropped or pasted.
  /// - Returns: The loop's wake-up and the card under way, which now says one more waits; nil when it isn't taken.
  mutating func add(_ drop: FileDrop) -> (wake: Hook?, current: TransferReport?)? {
    guard !visitOver, serving || drop.purpose == .dropped else {
      return nil
    }
    waiting.append(TransferJob(drop: drop))
    current?.waiting = waiting.count
    return (wake, current)
  }

  /// The person pressed the card's ✕.
  ///
  /// - Returns: What that does.
  mutating func cancelled() -> Cancel {
    if let job = paused, job.shown?.isCancellable == true {
      paused = nil
      cancelledOffer = job.cut?.offer
      return .waiting(job)
    }
    // Once its sending is over, empty files too are being placed there.
    guard current?.isCancellable == true, !isCancelled, over == nil else {
      return .nothing
    }
    isCancelled = true
    return .underWay(cancel)
  }

  /// The visit is over: nothing waits from now.
  ///
  /// - Returns: Whatever waited, for its turn or for the connection, which fails.
  mutating func closed() -> [TransferJob] {
    defer {
      visitOver = true
      paused = nil
      waiting = []
      cancelledOffer = nil
    }
    return (paused.map { [$0] } ?? []) + waiting
  }

  /// A session's loop begins.
  ///
  /// - Parameter wake: Wakes it when a drop comes.
  /// - Returns: The offer of a drop cancelled while it waited for the connection, which the other Mac is now told.
  mutating func serve(wake: @escaping Hook) -> FileOffer? {
    serving = true
    self.wake = wake
    defer { cancelledOffer = nil }
    return cancelledOffer
  }

  /// What the loop sends next: the drop a link cut first, then those waiting, in order.
  ///
  /// - Returns: The job, or nil when nothing waits.
  mutating func next() -> TransferJob? {
    if let paused {
      self.paused = nil
      return paused
    }
    return waiting.isEmpty ? nil : waiting.removeFirst()
  }

  /// A session's loop ended: drops wait for the next session.
  ///
  /// - Returns: The pastes still waiting, which fail, as one landing late could overwrite a newer copy there.
  mutating func stopServing() -> [TransferJob] {
    defer {
      waiting.removeAll { $0.drop.purpose != .dropped }
      serving = false
      wake = nil
    }
    return waiting.filter { $0.drop.purpose != .dropped }
  }

  /// The drop waiting for the connection shows again, once a paste's end took the card.
  ///
  /// - Returns: Its card, with how many wait behind it now; nil when none waits for the connection.
  mutating func showPaused() -> TransferReport? {
    guard var shown = paused?.shown else {
      return nil
    }
    shown.waiting = waiting.count
    current = shown
    return shown
  }

  /// A paste begins to hold its ⌘V.
  ///
  /// - Parameter told: Called with how the hold ended once its transfer has, or with nil when the patience ran out
  ///   first.
  /// - Returns: The paste's number, which its drop carries.
  mutating func hold(told: @escaping @Sendable (PasteHold.Step?) -> Void) -> Int {
    pastes += 1
    holds[pastes] = (PasteHold(), told)
    return pastes
  }

  /// A paste's patience ran out before its transfer ended: the input it held goes on, and its chip shows from now.
  ///
  /// - Parameter number: The paste's number.
  /// - Returns: What the hold does now, nil when it was over already, and its card when it is the one under way.
  mutating func ranOut(_ number: Int) -> (step: PasteHold.Step?, shown: TransferReport?) {
    guard let step = holds[number]?.hold.ranOut() else {
      return (nil, nil)
    }
    guard holding == number, var current else {
      return (step, nil)
    }
    current.hold = holds[number]?.hold
    self.current = current
    return (step, current)
  }

  /// A paste's transfer ended: so does its hold, unless the patience ran out first.
  ///
  /// - Parameters:
  ///   - drop: What was sent.
  ///   - end: How its transfer ended.
  /// - Returns: The hold as it ended, and what tells the paste waiting on it; nil for a drop.
  mutating func settle(_ drop: FileDrop, _ end: FileEnd) -> (hold: PasteHold, tell: Hook)? {
    guard let number = drop.hold, var holding = holds.removeValue(forKey: number) else {
      return nil
    }
    let step = holding.hold.ended(end)
    return (holding.hold, { [told = holding.told] in told(step) })
  }

  /// A new run of a transfer: nothing cancelled yet, unless it is the same transfer again, which keeps a cancel that
  /// came meanwhile; and the paste it is, if it is one.
  ///
  /// - Parameters:
  ///   - holding: The number of the paste it is; nil for a drop.
  ///   - again: Whether it is the run before taken up or sent again at once.
  mutating func start(holding: Int?, again: Bool = false) {
    isCancelled = again && isCancelled
    cancel = nil
    handed = 0
    over = nil
    self.holding = holding
  }

  /// The transfer under way shows a new stage: its card says how many wait behind it and, for a paste, how its ⌘V
  /// waits. One that ended is under way no more.
  ///
  /// - Parameter shown: The card, at its new stage.
  /// - Returns: The card to show.
  mutating func show(_ shown: TransferReport) -> TransferReport {
    let ended = if case .ended = shown.stage { true } else { false }
    var current = shown
    current.waiting = waiting.count
    if !ended, let holding {
      current.hold = holds[holding]?.hold
    }
    self.current = ended ? nil : current
    if ended {
      cancel = nil
      holding = nil
    }
    return current
  }

  /// Whether a run the person cancelled, that ended without the other Mac hearing so, as the link went first, ends
  /// there: it is never kept nor sent again, and the other Mac, when it holds part of it, is told on the next session.
  ///
  /// - Parameter cut: Where the run was cut, if the other Mac took it.
  /// - Returns: Whether the person cancelled it.
  mutating func cancelledRun(cut: TransferJob.Cut?) -> Bool {
    guard isCancelled else {
      return false
    }
    if let offer = cut?.offer {
      cancelledOffer = offer
    }
    return true
  }

  /// The transfer under way can now be told of a cancel.
  ///
  /// - Parameter cancel: Tells it.
  /// - Returns: Whether a cancel came before, which is then passed on at once.
  mutating func cancelling(_ cancel: @escaping Hook) -> Bool {
    self.cancel = cancel
    return isCancelled
  }

  /// The bytes handed so far, shown a whole percent at a time and never fewer than shown before: a transfer taken up
  /// starts a little behind where it was cut, and one whose file goes again from its start starts from that file.
  ///
  /// - Parameters:
  ///   - bytes: The bytes of files handed to the link.
  ///   - total: The bytes of every file.
  /// - Returns: The card, when it moved.
  mutating func sent(_ bytes: UInt64, of total: UInt64) -> TransferReport? {
    handed = bytes
    guard var current, case .sending(let before, _) = current.stage, bytes > before,
      Self.whole(before, of: total) != Self.whole(bytes, of: total) || bytes == total
    else {
      return nil
    }
    current.stage = .sending(sent: bytes, of: total)
    self.current = current
    return current
  }

  /// The transfer's sending is over, and the other Mac is given time to end its side.
  ///
  /// - Parameter now: When, on the continuous clock the side pace times transfers by.
  mutating func sendingOver(at now: ContinuousClock.Instant) {
    over = now
  }

  /// Keeps a job to go first once a session serves again, its card saying it waits for the connection where it stood.
  ///
  /// - Parameters:
  ///   - job: The job, as it is taken up.
  ///   - shown: Its card.
  /// - Returns: How it ends instead of being kept: once the visit is over, or when the person cancelled it meanwhile,
  ///   as the other Mac is then told on the next session; nil when it is kept.
  mutating func keep(_ job: TransferJob, shown: TransferReport) -> FileEnd? {
    guard !visitOver else {
      return .dropped
    }
    guard !cancelledRun(cut: job.cut) else {
      return .failed(.cancelled)
    }
    var current = shown
    current.waiting = waiting.count
    paused = job
    self.current = current
    return nil
  }

  /// A job that never runs again ended: no card is under way.
  ///
  /// - Returns: How many wait their turn, which its last card says.
  mutating func ended() -> Int {
    current = nil
    return waiting.count
  }

  private static func whole(_ bytes: UInt64, of total: UInt64) -> UInt64 {
    total == 0 ? percent : UInt64(Double(bytes) / Double(total) * Double(percent))
  }
}
