import EchoLink
import EchoWire

/// Where a visit's fetches stand: the session whose offers count, the let goes an offer may answer, the offer waiting
/// for Bring, what waits its turn, the fetch under way and the one a link cut. Every change is a step here that says
/// what is left to do outside it, so the rules are kept in one place and ``Fetches`` only carries them out.
///
/// An offer can't say which let go it answers. It is judged by the first of the let goes it may answer, those within
/// ``BringRule/within`` since the last offer taken; where a copy was made here between them, which of them it answers
/// is unknown, so it waits for Bring rather than come by itself. Where the person asked for what the other Mac copied
/// as any of them went, it comes as theirs, without Bring. On a device that takes copies as they are made, an offer
/// that comes while it holds the other Mac answers no let go (``BringRule``): what waits for Bring then stands unseen,
/// for the palette's Bring, and its card shows at the next let go. A newer copy that comes by itself takes the place of
/// an older one still coming by itself, which then never reaches the clipboard. Cancelling and taking the clipboard
/// are one decision here, whichever comes first. Once closed, nothing cut is kept.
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
    /// What waited its turn is removed, never fetched.
    case queued(FetchWanted)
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
  // When this Mac last let go, the let goes an offer may answer, each with the clipboard's change count then and
  // whether the person asked for what the other Mac copied, and whether an offer was taken since.
  private var letGo: Duration?
  private var answering: [(at: Duration, since: Int, asked: Bool)] = []
  private var taken = false
  private var asking: FilesOffered? {
    didSet {
      if asking == nil {
        unseen = false
      }
    }
  }
  // Whether the offer waiting for Bring came as it was made, its card not shown until the next let go.
  private var unseen = false
  // Whether the offer waiting for Bring came while a fetch was under way, so its card shows once that fetch ends.
  private var asksLater = false
  private var waiting: FetchWanted?
  // A drag a place took, waiting its turn: fetched before any copy waiting, in a slot of its own so neither takes
  // the other's place.
  private var dragging: FetchWanted?
  private var current: FetchWanted?
  private var held: FetchHeld?
  private var cancel: Hook?
  // Whether the fetch under way took the clipboard, after which a cancel comes too late, and whether a newer copy took
  // its place.
  private var claimed = false
  private var superseded = false
  // Whether the visit is over, after which nothing cut is kept.
  private var isClosed = false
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

  /// This Mac let go of the other: an offer may follow. One nobody asked for takes back what the person asked for at a
  /// let go before it, as what the other Mac offers next may be a copy made since, which then waits for Bring.
  ///
  /// - Parameters:
  ///   - now: When, on a clock that only goes forward.
  ///   - since: This Mac's clipboard's change count now.
  ///   - asked: Whether the person asked for what the other Mac copied as it let go (``BringRule``).
  /// - Returns: The offer that stood unseen, as it came while this device held the other Mac, whose card shows now;
  ///   once a fetch under way ends, when one is.
  @discardableResult
  mutating func letGo(at now: Duration, since: Int, asked: Bool = false) -> FilesOffered? {
    if taken {
      answering = []
    }
    let earlier = answering.filter { now - $0.at <= BringRule.within }
      .map { (at: $0.at, since: $0.since, asked: $0.asked && asked) }
    answering = earlier + [(now, since, asked)]
    letGo = now
    taken = false
    guard unseen else {
      return nil
    }
    unseen = false
    asksLater = current != nil
    return asksLater ? nil : asking
  }

  /// The other Mac offered what was copied there, as ``BringRule`` says. One from a session that ended is left. One to
  /// ask about while a fetch is under way waits for Bring unseen, its card shown once that fetch ends, so it never
  /// takes the place of the fetch's.
  ///
  /// - Parameters:
  ///   - offered: The offer.
  ///   - session: The session that offered it.
  ///   - writes: Whether this Mac's clipboard may take what comes.
  ///   - handedBack: Whether the person gave control back with the let go it answers.
  ///   - holding: This device's clipboard's change count now, while it holds the other Mac; nil while it doesn't.
  ///   - now: When, on the clock ``letGo(at:since:)`` was told by.
  /// - Returns: What becomes of it, the loop's wake-up when it is fetched now, and whether the card of an offer that
  ///   waited for Bring goes, as one made while this device held the other Mac takes its place unseen.
  mutating func offer(
    _ offered: FilesOffered,
    from session: Fetches.Session,
    writes: Bool,
    handedBack: Bool = false,
    holding: Int? = nil,
    at now: Duration
  ) -> (choice: BringRule.Choice, wake: Hook?, stop: Hook?, dropped: PartialArrival?, hides: Bool) {
    guard serving, self.session == session else {
      return (.leave, nil, nil, nil, false)
    }
    let fresh = answering.filter { now - $0.at <= BringRule.within }
    // What the person asked for at a let go is answered first, whether the device holds the Mac again by then or not.
    let made = alone.asMade && !fresh.contains(where: \.asked) ? holding : nil
    let counts = made == nil ? fresh : []
    let asked = counts.contains { $0.asked }
    var choice = BringRule.choice(
      for: offered,
      alone: alone,
      asked: asked,
      handedBack: handedBack,
      writes: writes,
      holding: made != nil,
      sinceLetGo: letGo.map { now - $0 },
      // A copy made as the device held the Mac may come after the let go, before the let go's own, which is newer.
      taken: taken && !alone.asMade
    )
    if choice == .bring, Set(counts.map(\.since)).count > 1 {
      choice = .ask
    }
    guard choice != .leave else {
      return (choice, nil, nil, nil, false)
    }
    let since = made ?? counts.first?.since ?? answering.last?.since ?? 0
    if made == nil {
      taken = true
      answering = answering.map { (at: $0.at, since: $0.since, asked: false) }
    }
    let shown = asking != nil && !unseen && !asksLater
    asking = choice == .ask ? offered : nil
    unseen = choice == .ask && made != nil
    asksLater = choice == .ask && current != nil && !unseen
    // On a device that takes copies as they are made, a newer copy waiting for Bring stops an older one coming by
    // itself, so it never lands over the newer copy the person may bring.
    let (stop, dropped) = choice == .bring || alone.asMade ? supersede() : (nil, nil)
    if asksLater || unseen {
      return (.leave, nil, stop, dropped, shown && unseen)
    }
    guard choice == .bring else {
      return (choice, nil, stop, dropped, false)
    }
    waiting = FetchWanted(taken: .copied(offered), since: since, asked: asked)
    return (choice, wake, stop, dropped, false)
  }

  /// Text copied on the other Mac came, on a device that takes copies as they are made: the offer waiting for Bring
  /// is no longer what was copied there, and goes.
  ///
  /// - Returns: Whether its card showed, and goes too.
  mutating func textCopied() -> Bool {
    guard alone.asMade, asking != nil else {
      return false
    }
    let shown = !unseen && !asksLater
    asking = nil
    asksLater = false
    return shown
  }

  // A newer copy comes by itself: an older one that came by itself, under way or kept for the connection, is no longer
  // wanted. One the person asked for, or that took the clipboard already, goes on.
  private mutating func supersede() -> (stop: Hook?, dropped: PartialArrival?) {
    var dropped: PartialArrival?
    if let held, !held.wanted.asked, case .copied = held.wanted.taken {
      self.held = nil
      dropped = held.partial
    }
    guard let current, !current.asked, case .copied = current.taken, !claimed, !isCancelled else {
      return (nil, dropped)
    }
    superseded = true
    isCancelled = true
    return (cancel, dropped)
  }

  /// Whether an offer waits for Bring.
  var asks: Bool {
    asking != nil
  }

  /// The person gave control back: one picture file waiting for Bring, as a let go before only covered the picture,
  /// comes by itself now, as it would have with that let go.
  ///
  /// - Parameter now: When, on the clock ``letGo(at:since:)`` was told by.
  /// - Returns: The loop's wake-up, when it comes.
  mutating func handedBack(at now: Duration) -> Hook? {
    let counts = answering.filter { now - $0.at <= BringRule.within }
    guard let asking, alone.takesAsPicture(asking), let since = counts.first?.since,
      Set(counts.map(\.since)).count == 1
    else {
      return nil
    }
    self.asking = nil
    waiting = FetchWanted(taken: .copied(asking), since: since, asked: false)
    return wake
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
    dragging = FetchWanted(taken: .dragged(drag, delivery), since: answering.last?.since ?? 0, asked: true)
    return (true, replaced, wake)
  }

  /// The person pressed the card's ✕: the fetch under way, else the one kept for the connection, else the copy waiting
  /// its turn, else the offer waiting for Bring. One that took the clipboard already is past cancelling.
  ///
  /// - Returns: What that does.
  mutating func cancelled() -> Cancel {
    guard current != nil else {
      if let held {
        self.held = nil
        return .waiting(held)
      }
      if let waiting {
        self.waiting = nil
        return .queued(waiting)
      }
      guard asking != nil else {
        return .nothing
      }
      asking = nil
      return .putAway
    }
    guard !isCancelled, !claimed else {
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

  /// Another visit took the clipboard.
  ///
  /// - Returns: The receiver's cancel of the fetch under way, and what came of one kept for the connection, to throw
  ///   away.
  mutating func withdrawn() -> (cancel: Hook?, dropped: PartialArrival?) {
    asking = nil
    waiting = nil
    let dropped = held?.partial
    held = nil
    guard current != nil, !claimed, !isCancelled else {
      return (nil, dropped)
    }
    isCancelled = true
    return (cancel, dropped)
  }

  /// The visit is over.
  ///
  /// - Returns: The fetch kept for the connection, which ends.
  mutating func closed() -> FetchHeld? {
    isClosed = true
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

  /// Takes the clipboard for the fetch under way, just before it is written there: from now a cancel comes too late.
  ///
  /// - Returns: Whether it may still write there: not once the person cancelled it or a newer copy took its place.
  mutating func claim() -> Bool {
    guard current != nil, !isCancelled else {
      return false
    }
    claimed = true
    return true
  }

  /// The other Mac's first answer came, or didn't: the race for it can no longer be told of a cancel.
  mutating func answered() {
    cancel = nil
  }

  /// Keeps a cut fetch, as it stood, to be taken up again, unless the person cancelled meanwhile or the visit is over.
  ///
  /// - Parameter held: The fetch, with what came of it.
  /// - Returns: Whether it is kept.
  mutating func keep(_ held: FetchHeld) -> Bool {
    guard !isCancelled, !isClosed else {
      return false
    }
    self.held = held
    return true
  }

  /// A fetch's run ended. Cut, it stays kept as ``CutRule`` says, unless the person cancelled it as its stream ended;
  /// else what was kept of it goes.
  ///
  /// - Parameters:
  ///   - ended: How the run ended.
  ///   - resumed: Whether the run took the fetch up.
  ///   - sessionEnding: Whether the session is ending, as when its link dropped.
  /// - Returns: What came of a cut fetch that isn't kept after all, to throw away, whether a newer copy took its
  ///   place, which ends it unseen, whether the person cancelled the cut fetch meanwhile, and the offer that came
  ///   meanwhile and waits for Bring, whose card shows now.
  mutating func finished(
    _ ended: FetchReport.Stage,
    resumed: Bool,
    sessionEnding: Bool
  ) -> (dropped: PartialArrival?, superseded: Bool, cancelled: Bool, asks: FilesOffered?) {
    let superseded = superseded
    current = nil
    cancel = nil
    self.superseded = false
    let asks = asksLater ? asking : nil
    asksLater = false
    guard case .paused = ended, let held else {
      return (nil, superseded, false, asks)
    }
    guard !isCancelled else {
      self.held = nil
      return (held.partial, superseded, true, asks)
    }
    switch CutRule.next(after: .cut, resumable: true, resuming: resumed, sessionEnding: sessionEnding) {
    case .keep, .resumeNow:
      return (nil, superseded, false, asks)
    case .end, .sendAgain:
      self.held = nil
      return (held.partial, superseded, false, asks)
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
    let asked = unseen ? nil : asking.map { FetchReport($0, stage: .ended(.dropped)) }
    let shown = asked ?? left?.report(.ended(.dropped))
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
      answering = []
      taken = false
    }
    return dragging
  }

  // A fetch's run begins: nothing cancelled yet.
  private mutating func underWay(_ wanted: FetchWanted) {
    current = wanted
    cancel = nil
    isCancelled = false
    claimed = false
    superseded = false
  }
}
