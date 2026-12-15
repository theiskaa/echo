import EchoLink
import EchoWire

/// Where a visit's fetches stand: the session whose offers count, the offer waiting for Bring, what waits its turn,
/// the fetch under way and the one a link cut. Every change is a step here that says what is left to do outside it,
/// so the rules are kept in one place and ``Fetches`` only carries them out.
struct FetchQueue {
  /// Something to call once the step is taken: the loop's wake-up, the receiver's cancel, or a waiter going on.
  typealias Hook = @Sendable () -> Void

  /// What the person's cancel does.
  enum Cancel {
    /// A fetch kept for the connection ends: what came of it is thrown away.
    case waiting(FetchHeld)
    /// The fetch under way is cancelled, and its receiver told, if it can be yet.
    case underWay(Hook?)
    /// The offer waiting for Bring is put away.
    case putAway
    /// Nothing changes.
    case nothing
  }

  /// What the session's loop does next.
  enum Next {
    /// Takes up the fetch a link cut.
    case resume(FetchHeld)
    /// Fetches from the start.
    case fetch(FetchWanted)
  }

  // Progress is reported each whole percent, not each piece.
  private static let percent: UInt64 = 100

  // What this device takes by itself.
  private let alone: BringAlone

  // The session fetching now, counted up, and whether it still is.
  private var session = Fetches.Session.none
  private var serving = false
  // When this Mac last let go, the clipboard's change count then, and whether an offer was taken since.
  private var letGo: Duration?
  private var since = 0
  private var taken = false
  private var asking: FilesOffered?
  private var waiting: FetchWanted?
  // A drag a place took, waiting its turn: fetched before any copy waiting, in a slot of its own so neither takes
  // the other's place.
  private var dragging: FetchWanted?
  private var current: FetchWanted?
  private var held: FetchHeld?
  private var cancel: Hook?
  // The share of the fetch under way last reported, in whole percent.
  private var shown: UInt64 = 0
  private var wake: Hook?
  // Those waiting for nothing to be under way or waiting, by a number each.
  private var settling: [Int: Hook] = [:]
  private var waiters = 0

  /// Whether the person cancelled the fetch under way.
  private(set) var isCancelled = false

  /// Creates the queue, with nothing offered or fetched yet.
  ///
  /// - Parameter alone: What this device takes by itself (``BringAlone``).
  init(alone: BringAlone) {
    self.alone = alone
  }

  /// Whether no fetch is under way or waiting; one kept for the connection counts only while a session serves, which
  /// may take it up, as one kept with none serving can't move.
  var isSettled: Bool {
    current == nil && waiting == nil && dragging == nil && (held == nil || !serving)
  }

  /// A session starts: from now only what it offers may be fetched, and nothing of the session before stands.
  ///
  /// - Returns: The session's turn, and the drag that was waiting, whose promises fail.
  mutating func begin() -> (session: Fetches.Session, dropped: FetchWanted?) {
    session = session.next
    serving = true
    return (session, forget())
  }

  /// This Mac let go of the other: an offer may follow.
  ///
  /// - Parameters:
  ///   - now: When, on a clock that only goes forward.
  ///   - since: This Mac's clipboard's change count now.
  mutating func letGo(at now: Duration, since: Int) {
    letGo = now
    self.since = since
    taken = false
  }

  /// The other Mac offered what was copied there, as ``BringRule`` says. One from a session that ended is left, and so
  /// is one to ask about while a fetch is under way, so its card never takes the place of the fetch's.
  ///
  /// - Parameters:
  ///   - offered: The offer.
  ///   - session: The session that offered it.
  ///   - writes: Whether this Mac's clipboard may take what comes.
  ///   - now: When, on the clock ``letGo(at:since:)`` was told by.
  /// - Returns: What becomes of it, and the loop's wake-up when it is fetched now.
  mutating func offer(
    _ offered: FilesOffered,
    from session: Fetches.Session,
    writes: Bool,
    at now: Duration
  ) -> (choice: BringRule.Choice, wake: Hook?) {
    guard serving, self.session == session else {
      return (.leave, nil)
    }
    var choice = BringRule.choice(
      for: offered,
      alone: alone,
      writes: writes,
      sinceLetGo: letGo.map { now - $0 },
      taken: taken
    )
    if choice == .ask, current != nil {
      choice = .leave
    }
    guard choice != .leave else {
      return (choice, nil)
    }
    taken = true
    asking = choice == .ask ? offered : nil
    if choice == .bring {
      waiting = FetchWanted(taken: .copied(offered), since: since, asked: false)
    }
    return (choice, choice == .bring ? wake : nil)
  }

  /// The person pressed Bring: the offer waiting for it is fetched.
  ///
  /// - Parameter since: This Mac's clipboard's change count now.
  /// - Returns: The loop's wake-up, when an offer waited.
  mutating func bring(since: Int) -> Hook? {
    guard let asking else {
      return nil
    }
    self.asking = nil
    waiting = FetchWanted(taken: .copied(asking), since: since, asked: true)
    return wake
  }

  /// A place took the drop of what a drag carries: it is fetched next, in place of any drag waiting.
  ///
  /// - Parameters:
  ///   - drag: The drag.
  ///   - session: The session that offered it.
  ///   - delivery: Where what comes goes.
  /// - Returns: Whether it is taken, one from a session that ended never; the drag it replaced, whose promises fail;
  ///   and the loop's wake-up.
  mutating func drag(
    _ drag: DragOffered,
    from session: Fetches.Session,
    delivery: DragDelivery
  ) -> (taken: Bool, replaced: FetchWanted?, wake: Hook?) {
    guard serving, self.session == session else {
      return (false, nil, nil)
    }
    let replaced = dragging
    dragging = FetchWanted(taken: .dragged(drag, delivery), since: since, asked: true)
    return (true, replaced, wake)
  }

  /// The person pressed the card's ✕.
  ///
  /// - Returns: What that does.
  mutating func cancelled() -> Cancel {
    guard current != nil else {
      if let held {
        self.held = nil
        return .waiting(held)
      }
      guard asking != nil else {
        return .nothing
      }
      asking = nil
      return .putAway
    }
    guard !isCancelled else {
      return .nothing
    }
    isCancelled = true
    return .underWay(cancel)
  }

  /// The visit is being left: what the person asked for is cancelled, and an offer waiting for Bring dropped; what
  /// came by itself goes on.
  ///
  /// - Returns: The drag that was waiting, whose promises fail, and the receiver's cancel when a fetch the person
  ///   asked for is under way.
  mutating func left() -> (dropped: FetchWanted?, cancel: Hook?) {
    asking = nil
    if waiting?.asked == true {
      waiting = nil
    }
    defer { dragging = nil }
    guard current?.asked == true, !isCancelled else {
      return (dragging, nil)
    }
    isCancelled = true
    return (dragging, cancel)
  }

  /// The visit is over.
  ///
  /// - Returns: The fetch kept for the connection, which ends.
  mutating func closed() -> FetchHeld? {
    defer { held = nil }
    return held
  }

  /// Someone waits for the fetches to settle.
  ///
  /// - Parameter settled: Called once they have.
  /// - Returns: The waiter's number, or nil when they are settled already and nothing is kept.
  mutating func wait(settled: @escaping Hook) -> Int? {
    guard !isSettled else {
      return nil
    }
    waiters += 1
    settling[waiters] = settled
    return waiters
  }

  /// A waiter stopped waiting.
  ///
  /// - Parameter waiter: Its number.
  mutating func stopWaiting(_ waiter: Int) {
    settling[waiter] = nil
  }

  /// Those waiting for the fetches to settle, once they have: each goes on, and none waits any more.
  ///
  /// - Returns: The waiters to let go on.
  mutating func settled() -> [Hook] {
    guard isSettled else {
      return []
    }
    defer { settling = [:] }
    return Array(settling.values)
  }

  /// A session's loop begins.
  ///
  /// - Parameter wake: Wakes it when an offer is to be fetched.
  mutating func serve(wake: @escaping Hook) {
    self.wake = wake
  }

  /// What the loop does next: the fetch a link cut first, then a drag a place took, then a copy. Its run begins, with
  /// nothing cancelled yet, so a cancel from here reaches it as one under way.
  ///
  /// - Returns: The fetch to run, or nil when nothing waits.
  mutating func next() -> Next? {
    if let held {
      self.held = nil
      underWay(held.wanted)
      return .resume(held)
    }
    guard let wanted = dragging ?? waiting else {
      return nil
    }
    if dragging != nil {
      dragging = nil
    } else {
      waiting = nil
    }
    underWay(wanted)
    return .fetch(wanted)
  }

  /// A fetch's card as its run begins, from what came of it so far. A drag's bytes are counted only as its transfer
  /// begins, so its share starts from nothing, where a copy of no bytes has nothing more to show.
  ///
  /// - Parameters:
  ///   - wanted: The fetch.
  ///   - taken: The bytes that came of it before, none unless it is taken up.
  /// - Returns: The card.
  mutating func began(_ wanted: FetchWanted, from taken: UInt64) -> FetchReport {
    let bytes = wanted.bytes
    let unknown: UInt64
    if case .dragged = wanted.taken {
      unknown = 0
    } else {
      unknown = Self.percent
    }
    shown = bytes == 0 ? unknown : taken * Self.percent / bytes
    return wanted.report(.getting(taken: taken, of: bytes))
  }

  /// More of the fetch came. Never back: a fetch taken up whose file comes again from its start stays where it was
  /// until it passes it.
  ///
  /// - Parameters:
  ///   - taken: The bytes of files taken so far.
  ///   - wanted: The fetch.
  /// - Returns: The card, when it moved by a whole percent.
  mutating func took(_ taken: UInt64, of wanted: FetchWanted) -> FetchReport? {
    let bytes = wanted.bytes
    let whole = bytes == 0 ? Self.percent : taken * Self.percent / bytes
    guard whole > shown else {
      return nil
    }
    shown = whole
    return wanted.report(.getting(taken: taken, of: bytes))
  }

  /// The fetch under way can now be told of a cancel.
  ///
  /// - Parameter cancel: Tells it.
  /// - Returns: Whether a cancel came before, which is then passed on at once.
  mutating func cancelling(_ cancel: @escaping Hook) -> Bool {
    self.cancel = cancel
    return isCancelled
  }

  /// The other Mac's first answer came, or didn't: the race for it can no longer be told of a cancel.
  mutating func answered() {
    cancel = nil
  }

  /// Keeps a cut fetch, as it stood, to be taken up again, unless the person cancelled meanwhile.
  ///
  /// - Parameter held: The fetch, with what came of it.
  /// - Returns: Whether it is kept.
  mutating func keep(_ held: FetchHeld) -> Bool {
    guard !isCancelled else {
      return false
    }
    self.held = held
    return true
  }

  /// A fetch's run ended. Cut, it stays kept as ``CutRule`` says; else what was kept of it goes.
  ///
  /// - Parameters:
  ///   - ended: How the run ended.
  ///   - resumed: Whether the run took the fetch up.
  ///   - sessionEnding: Whether the session is ending, as when its link dropped.
  /// - Returns: What came of a cut fetch that isn't kept after all, to throw away.
  mutating func finished(_ ended: FetchReport.Stage, resumed: Bool, sessionEnding: Bool) -> PartialArrival? {
    current = nil
    cancel = nil
    guard case .paused = ended, let held else {
      return nil
    }
    switch CutRule.next(after: .cut, resumable: true, resuming: resumed, sessionEnding: sessionEnding) {
    case .keep, .resumeNow:
      return nil
    case .end, .sendAgain:
      self.held = nil
      return held.partial
    }
  }

  /// A session's loop ended: an offer waiting fails, as its number ends with the session. A session that a newer one
  /// took over from changes nothing.
  ///
  /// - Parameter session: The session that ended.
  /// - Returns: The card of what was waiting, as dropped, and the drag that was waiting, whose promises fail; nil when
  ///   the session is no longer the one fetching.
  mutating func ended(_ session: Fetches.Session) -> (shown: FetchReport?, dropped: FetchWanted?)? {
    guard self.session == session else {
      return nil
    }
    defer {
      serving = false
      wake = nil
    }
    let left = dragging ?? waiting
    let shown = asking.map { FetchReport($0, stage: .ended(.dropped)) } ?? left?.report(.ended(.dropped))
    return (shown, forget())
  }

  // Nothing offered stands, and no let go counts: a session's offers end with it. The drag that was waiting, whose
  // promises then fail.
  private mutating func forget() -> FetchWanted? {
    defer {
      asking = nil
      waiting = nil
      dragging = nil
      letGo = nil
      taken = false
    }
    return dragging
  }

  // A fetch's run begins: nothing cancelled yet.
  private mutating func underWay(_ wanted: FetchWanted) {
    current = wanted
    cancel = nil
    isCancelled = false
  }
}
