import EchoLink
import EchoWire

/// Where a visit's transfers stand: the drop a link cut, those waiting their turn, and the card of the one under way.
/// Every change is a step here that says what is left to do outside it, so the rules are kept in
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

  /// What becomes of a job kept for the next session.
  enum Kept {
    /// It waits, its card saying so.
    case waits(TransferReport)
    /// It ends instead, so.
    case ends(FileEnd)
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
  // When the transfer's sending was over, if the other Mac was then given time to end its side: on the clock the
  // side pace times a transfer by, for the log, and on nothing else.
  private var over: Duration?
  // Why the job under way goes, from the moment it is taken from those waiting until it ends; nil while none is.
  private var active: FilePurpose?
  private(set) var serving = false

  /// Whether the job under way is a paste, which a cut ends for good, as it never takes one up again.
  var sendsPaste: Bool {
    active == .pastedFiles || active == .pastedPicture
  }
  // Whether a drop let go at a place waits, on each session, until the visit knows which display it shows.
  private let awaitsDisplay: Bool
  // Whether the visit knows which display the session shows, so a drop let go at a place may be offered; drops taken
  // up, and pastes, need no place.
  private var placesKnown: Bool
  // Whether the other Mac on the session keeps files sent to be kept; nil until the session knows, while those asked
  // to be kept wait.
  private(set) var keeps: Bool?
  // The visit is over: nothing waits from now.
  private var visitOver = false
  // The last drop that failed and may go again, held with its files until it is taken, let go or another goes.
  private(set) var failed: FileDrop?
  // Whether such a drop is held at all.
  private let holdsFailed: Bool
  // The offer of a drop cancelled while it waited for the connection, whose other half is told on the next session.
  private var cancelledOffer: FileOffer?
  // The ``TransferReport/order`` of the last card made, each in the step that made it.
  private var made = 0
  // Tells the session a viewport of another display it held back may go, once no offer at a place waits for its answer.
  private var answered: Hook?

  /// Whether a drop's offer at a place waits for the other Mac's answer, from just before its place is asked a last
  /// time: the Mac places it on whichever display it shows as the offer comes, so no viewport of another display goes
  /// meanwhile.
  private(set) var holdsDisplay = false

  /// Whether the person cancelled the transfer under way.
  private(set) var isCancelled = false

  /// Creates the queue, empty.
  ///
  /// - Parameters:
  ///   - awaitsDisplay: Whether a drop let go at a place waits, on each session, until ``knowsPlaces()``; it
  ///   goes in its turn unless said.
  ///   - holdsFailed: Whether a drop that failed and may go again is held for that; not unless said.
  init(awaitsDisplay: Bool = false, holdsFailed: Bool = false) {
    self.awaitsDisplay = awaitsDisplay
    self.holdsFailed = holdsFailed
    placesKnown = !awaitsDisplay
  }

  /// The stage of the card as last shown, which the sender's progress moves on.
  var stage: TransferReport.Stage? {
    current?.stage
  }

  /// What the transfer under way handed to the link so far, and when its sending was over, for the side pace's log.
  ///
  /// - Parameter now: The time now on the clock the side pace times transfers by, taken as when it was over if the
  ///   other Mac was never given time to end its side.
  /// - Returns: The bytes handed, and when the sending was over.
  func sending(now: Duration) -> (handed: UInt64, over: Duration) {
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
    return (wake, current.map { stamped($0) })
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

  /// A drop ended: it is held where it may go again, until the person answers its card.
  ///
  /// - Parameters:
  ///   - drop: The drop.
  ///   - end: How it ended.
  /// - Returns: Whether it is held; its files are let go at once otherwise.
  mutating func holds(_ drop: FileDrop, after end: FileEnd) -> Bool {
    guard holdsFailed, !visitOver, drop.purpose == .dropped, end.sendsAgain else {
      return false
    }
    failed = drop
    return true
  }

  /// The drop held to go again leaves the queue: to go again, or to be let go with its files.
  ///
  /// - Returns: The drop; nil when none is held.
  mutating func takeFailed() -> FileDrop? {
    defer { failed = nil }
    return failed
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
  /// - Parameters:
  ///   - wake: Wakes it when a drop comes.
  ///   - answered: Tells the session a viewport it held back may go; nothing unless said.
  /// - Returns: The offer of a drop cancelled while it waited for the connection, which the other Mac is now told.
  mutating func serve(wake: @escaping Hook, answered: Hook? = nil) -> FileOffer? {
    serving = true
    self.wake = wake
    self.answered = answered
    defer { cancelledOffer = nil }
    return cancelledOffer
  }

  /// What the loop sends next: the drop a link cut first, then those waiting, in order; any drop offered afresh only
  /// once the visit knows the display the session shows (``mayOffer``), and anything asked to be kept only once the
  /// session knows whether the other Mac keeps it. Taken, it is under way at once, in the same step, so a cancel or a
  /// paste dropped from now reaches it.
  ///
  /// - Returns: The job, or nil when nothing waits that may go.
  mutating func next() -> TransferJob? {
    let job: TransferJob
    if let paused, paused.cut != nil || placed(paused) && offerable(paused) {
      self.paused = nil
      job = paused
    } else if paused != nil {
      return nil
    } else if let first = waiting.first, placed(first), offerable(first) {
      job = waiting.removeFirst()
    } else {
      return nil
    }
    isCancelled = false
    begin(job.purpose)
    return job
  }

  /// The session knows whether the other Mac keeps files sent to be kept, or knows it no longer, as a new session
  /// begins.
  ///
  /// - Parameter keeps: Whether it does; nil while not known.
  /// - Returns: The loop's wake-up, once it is known.
  mutating func knowsKeeping(_ keeps: Bool?) -> Hook? {
    self.keeps = keeps
    return keeps == nil ? nil : wake
  }

  // Whether a job may be offered afresh as far as keeping goes: one asked to be kept once the session knows.
  private func offerable(_ job: TransferJob) -> Bool {
    !job.drop.kept && !job.drop.placesNever || keeps != nil
  }

  // Whether a job may be offered afresh as far as its place goes: a drop let go at a place once the visit knows the
  // display the session shows; one never placed, or no drop, at once.
  private func placed(_ job: TransferJob) -> Bool {
    placesKnown || job.drop.purpose != .dropped || job.drop.placesNever
  }

  /// Whether a drop may be offered afresh now, as the visit knows the display the session shows.
  var mayOffer: Bool {
    placesKnown
  }

  /// Whether a job sent again may be offered afresh now: as ``next()`` takes one, once its place and whether the other
  /// Mac keeps it are known, so one to be saved never ends as not kept only because the new session hasn't said yet.
  ///
  /// - Parameter job: The job.
  /// - Returns: Whether it may.
  func mayOfferAfresh(_ job: TransferJob) -> Bool {
    placed(job) && offerable(job)
  }

  /// The visit knows which display the session shows: drops let go at a place may be offered, until it ends. Word that
  /// comes while no session serves is of one that ended, and changes nothing.
  ///
  /// - Returns: The loop's wake-up.
  mutating func knowsPlaces() -> Hook? {
    guard serving else {
      return nil
    }
    placesKnown = true
    return wake
  }

  /// A session's loop ended: drops wait for the next session.
  ///
  /// - Returns: The pastes still waiting, which fail, as one landing late could overwrite a newer copy there.
  mutating func stopServing() -> [TransferJob] {
    defer {
      waiting.removeAll { $0.drop.purpose != .dropped }
      serving = false
      holdsDisplay = false
      answered = nil
      placesKnown = !awaitsDisplay
      keeps = nil
      wake = nil
    }
    return waiting.filter { $0.drop.purpose != .dropped }
  }

  /// A drop's offer at a place is about to be asked a last time where it lands, or its answer came.
  ///
  /// - Parameter held: Whether it waits for its answer.
  /// - Returns: What tells the session a viewport it held back may go, once none waits any more.
  mutating func holdDisplay(_ held: Bool) -> Hook? {
    defer { holdsDisplay = held }
    return holdsDisplay && !held ? answered : nil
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
    return stamped(shown)
  }

  /// Every paste waiting leaves the queue, and the one under way is cancelled, from the moment it was taken, if
  /// cancelling still changes anything; drops stay as they are, as do files pasted to be kept taken up after a cut.
  ///
  /// - Returns: The pastes that waited, which fail, the cancel of the one under way, if it is told now, and the card
  ///   under way, which says how many wait behind it.
  mutating func droppedPastes() -> (waiting: [TransferJob], cancel: Hook?, current: TransferReport?) {
    let pastes = waiting.filter { $0.drop.purpose != .dropped }
    waiting.removeAll { $0.drop.purpose != .dropped }
    current?.waiting = waiting.count
    let card = current.map { stamped($0) }
    guard sendsPaste, current?.isCancellable ?? true, !isCancelled, over == nil else {
      return (pastes, nil, card)
    }
    isCancelled = true
    return (pastes, cancel, card)
  }

  /// The same transfer runs again, taken up or sent again at once: a cancel that came meanwhile is kept.
  mutating func again() {
    begin(active)
  }

  /// The transfer under way shows a new stage: its card says how many wait behind it. One that ended is under way no
  /// more.
  ///
  /// - Parameter shown: The card, at its new stage.
  /// - Returns: The card to show.
  mutating func show(_ shown: TransferReport) -> TransferReport {
    let ended = if case .ended = shown.stage { true } else { false }
    var current = shown
    current.waiting = waiting.count
    self.current = ended ? nil : current
    if ended {
      cancel = nil
      active = nil
    }
    return stamped(current)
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
    return stamped(current)
  }

  /// The transfer's sending is over, and the other Mac is given time to end its side.
  ///
  /// - Parameter now: When, on the clock the side pace times transfers by.
  mutating func sendingOver(at now: Duration) {
    over = now
  }

  /// Keeps a job to go first once a session serves again, its card saying it waits for the connection where it stood.
  ///
  /// - Parameters:
  ///   - job: The job, as it is taken up.
  ///   - shown: Its card.
  /// - Returns: Its card, kept, or how it ends instead: once the visit is over, or when the person cancelled it
  ///   meanwhile, as the other Mac is then told on the next session.
  mutating func keep(_ job: TransferJob, shown: TransferReport) -> Kept {
    guard !visitOver else {
      return .ends(.dropped)
    }
    guard !cancelledRun(cut: job.cut) else {
      return .ends(.failed(.cancelled))
    }
    var current = shown
    current.waiting = waiting.count
    paused = job
    self.current = current
    return .waits(stamped(current))
  }

  /// A job that never runs again ended: no card is under way, unless it only waited, as a paste dropped from those
  /// waiting, which leaves the one under way as it is.
  ///
  /// - Parameters:
  ///   - shown: Its last card.
  ///   - waited: Whether it only waited.
  /// - Returns: Its last card, saying how many wait their turn.
  mutating func ended(_ shown: TransferReport, waited: Bool = false) -> TransferReport {
    if !waited {
      current = nil
    }
    var shown = shown
    shown.waiting = waiting.count
    return stamped(shown)
  }

  // A run begins: no cancel can be told yet, nothing is handed, and its sending isn't over.
  private mutating func begin(_ purpose: FilePurpose?) {
    cancel = nil
    handed = 0
    over = nil
    active = purpose
  }

  // A card, placed after every one made before it.
  private mutating func stamped(_ card: TransferReport) -> TransferReport {
    made += 1
    var card = card
    card.order = made
    return card
  }

  private static func whole(_ bytes: UInt64, of total: UInt64) -> UInt64 {
    total == 0 ? percent : UInt64(Double(bytes) / Double(total) * Double(percent))
  }
}
