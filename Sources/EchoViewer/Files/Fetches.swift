import EchoLink
import EchoWire
import Foundation
import Synchronization

/// The files and pictures the other Mac offers in one visit, fetched one at a time on the link of the session that
/// offered them: what ``BringRule`` brings comes by itself, what it asks about waits for Bring, and a newer offer takes
/// the place of one waiting. What comes is checked by ``TakeGate`` and ``FileIntake``, kept, and put on this Mac's
/// clipboard, or shown in Finder when something was copied here since. Offer numbers are counted in a session: one from
/// a session that ended is never fetched, and an offer waiting when the link drops ends with it. A fetch the link cuts
/// is kept, with what came of it, and goes on from where it stopped on the visit's next session, as ``CutRule`` says.
/// What a drag out of the picture carries is fetched once a place on this Mac takes the drop, ahead of any copy
/// waiting, and handed to the drag's promises rather than the clipboard; a drag the link cuts isn't kept, as the place
/// it was dropped on stops waiting.
public actor Fetches {
  /// One session's turn at fetching: what it offers is fetched only on its own link.
  public struct Session: Equatable, Sendable {
    private let number: Int

    /// No session yet: the turn before the first.
    static let none = Session(number: 0)

    /// The turn after this one.
    var next: Session {
      Session(number: number + 1)
    }
  }

  // How long the other Mac is given to answer a fetch, as it gives a new stream to say what it is: it answers at once,
  // or after looking at the offer again.
  static let answerWithin = Duration.seconds(5)

  let bringing: Bringing
  let report: @Sendable (FetchReport?) -> Void
  let pause: @Sendable (Duration) async throws -> Void
  let elapsed: @Sendable () -> Duration
  let queue: Mutex<FetchQueue>

  /// Creates the visit's fetches, none yet.
  ///
  /// - Parameters:
  ///   - bringing: Where fetched files arrive and go.
  ///   - clock: What the waits for the other Mac's answer sleep on, what tells how long ago this Mac let go, and what
  ///     each fetch is timed by.
  ///   - report: Told every change of the offer or fetch shown, nil once there is none, on no particular thread.
  public init(
    bringing: Bringing,
    clock: any Clock<Duration> = ContinuousClock(),
    report: @escaping @Sendable (FetchReport?) -> Void
  ) {
    self.init(bringing: bringing, pause: { try await clock.sleep(for: $0) }, elapsed: clock.elapsed(), report: report)
  }

  /// Creates the visit's fetches, none yet, with each use of the clock given on its own.
  ///
  /// - Parameters:
  ///   - bringing: Where fetched files arrive and go.
  ///   - pause: Waits for the other Mac's answer and for it to end its side after a cancel.
  ///   - elapsed: Time on a clock that only goes forward, which tells how long ago this Mac let go and times each
  ///     fetch.
  ///   - report: Told every change of the offer or fetch shown, nil once there is none, on no particular thread.
  init(
    bringing: Bringing,
    pause: @escaping @Sendable (Duration) async throws -> Void,
    elapsed: @escaping @Sendable () -> Duration,
    report: @escaping @Sendable (FetchReport?) -> Void
  ) {
    self.bringing = bringing
    queue = Mutex(FetchQueue(alone: bringing.alone))
    self.pause = pause
    self.elapsed = elapsed
    self.report = report
  }

  /// A session starts: from now only what it offers may be fetched, and nothing of the session before stands.
  ///
  /// - Returns: The session's turn, which its offers come with.
  public nonisolated func begin() -> Session {
    let (session, dropped) = queue.withLock { $0.begin() }
    dropped?.failDelivery()
    return session
  }

  /// This Mac let go of the other: an offer may follow.
  ///
  /// - Parameters:
  ///   - since: This Mac's clipboard's change count now, which tells a copy made here after.
  ///   - asked: Whether the person asked for what the other Mac copied, which then comes without Bring.
  public nonisolated func letGo(since: Int, asked: Bool = false) {
    let now = elapsed()
    queue.withLock { $0.letGo(at: now, since: since, asked: asked) }
  }

  /// The other Mac offered what was copied there: fetched now, shown with Bring, or left, as ``BringRule`` says. One
  /// from a session that ended is left; one to ask about while a fetch is under way shows with Bring once that fetch
  /// ends, so its card never takes the place of the fetch's.
  ///
  /// - Parameters:
  ///   - offered: The offer.
  ///   - session: The session that offered it.
  ///   - writes: Whether this Mac's clipboard may take what comes: the person took control in this visit.
  ///   - holding: This device's clipboard's change count now, while it holds the other Mac, as an offer then is a copy
  ///     made as it held it; nil while it doesn't.
  public nonisolated func offer(
    _ offered: FilesOffered,
    from session: Session,
    writes: Bool,
    holding: Int? = nil
  ) {
    let now = elapsed()
    let ((choice, wake, stop, dropped), ask) = queue.withLock {
      ($0.offer(offered, from: session, writes: writes, holding: holding, at: now), $0.ask)
    }
    Log.files.notice(
      """
      The other Mac offered its copy: \(String(describing: offered.purpose), privacy: .public), \
      \(offered.items, privacy: .public) items, \(offered.bytes, privacy: .public) bytes; \
      \(String(describing: choice), privacy: .public)
      """
    )
    dropped?.store.discard()
    stop?()
    // A copy waiting its turn that the newer one took the place of may have been the last thing to settle.
    settle()
    switch choice {
    case .bring:
      wake?()
    case .ask:
      report(FetchReport(offered, stage: .asking, ask: ask))
    case .tooBig:
      report(FetchReport(offered, stage: .tooBig))
    case .leave:
      break
    }
  }

  /// Text copied on the other Mac came: on a device that takes copies as they are made, the offer waiting for Bring
  /// goes, its card too, as it is no longer what was copied there.
  public nonisolated func textCopied() {
    if queue.withLock({ $0.textCopied() }) {
      report(nil)
    }
  }

  /// The person pressed Bring: the offer waiting for it is fetched, whether or not its card shows yet, or with `ask`,
  /// only the one whose card showed, never one that took its place since.
  ///
  /// - Parameters:
  ///   - since: This Mac's clipboard's change count now.
  ///   - ask: The number of the offer whose card showed (``FetchReport/ask``); nil for whichever waits.
  /// - Returns: Whether an offer was brought.
  @discardableResult
  public nonisolated func bring(since: Int, ask: Int? = nil) -> Bool {
    let (brought, wake) = queue.withLock { queue in
      let waited = queue.asks
      let wake = queue.bring(since: since, ask: ask)
      return (waited && !queue.asks, wake)
    }
    wake?()
    return brought
  }

  /// The other Mac said the newest let go sent nothing copied there: what was asked for with it was answered, so a copy
  /// made there after it is taken as one made with no ask.
  public nonisolated func nothingCopied() {
    queue.withLock { $0.nothingCopied() }
  }

  /// A place on this Mac took the drop of what a drag out of the picture carries: it is fetched next, on the link of
  /// the session that offered it, and handed to `delivery` once whole. One from a session that ended fails at once.
  ///
  /// - Parameters:
  ///   - drag: The drag.
  ///   - session: The session that offered it.
  ///   - delivery: Where what comes goes.
  public nonisolated func fetch(drag: DragOffered, from session: Session, delivery: DragDelivery) {
    let (taken, replaced, wake) = queue.withLock { $0.drag(drag, from: session, delivery: delivery) }
    guard taken else {
      delivery.failed()
      return
    }
    replaced?.failDelivery()
    wake?()
  }

  /// The person pressed the card's ✕: a fetch under way is cancelled, the other Mac told and nothing kept; one waiting
  /// for the connection ends, and what came of it is thrown away; else an offer waiting for Bring is put away.
  ///
  /// - Parameter ask: On a card that asks, the number of the offer it asked about (``FetchReport/ask``), which alone
  ///   is put away; nil for a card that doesn't ask.
  public nonisolated func cancel(ask: Int? = nil) {
    switch queue.withLock({ $0.cancelled(ask: ask) }) {
    case .waiting(let held):
      held.partial.store.discard()
      report(held.wanted.report(.ended(.failed(.cancelled))))
    case .underWay(let cancel):
      cancel?()
    case .queued(let wanted):
      wanted.failDelivery()
      report(wanted.report(.ended(.failed(.cancelled))))
    case .putAway:
      report(nil)
    case .nothing:
      break
    }
  }

  /// The visit is being left: what the person asked for is cancelled, and an offer waiting for Bring dropped; what
  /// came by itself goes on, as it was copied to be pasted once the window is gone.
  public nonisolated func leave() {
    let (dropped, cancel) = queue.withLock { $0.left() }
    dropped?.failDelivery()
    cancel?()
  }

  /// Another visit took this device's clipboard: what came by itself and still comes can't be put there any more, so
  /// it stops, the other Mac told, and nothing waits after it.
  public nonisolated func withdraw() {
    let (cancel, dropped) = queue.withLock { $0.withdrawn() }
    dropped?.store.discard()
    cancel?()
  }

  /// The visit is over: a fetch waiting for the connection ends, and what came of it is thrown away.
  public nonisolated func close() {
    if let held = queue.withLock({ $0.closed() }) {
      held.partial.store.discard()
      report(held.wanted.report(.ended(.dropped)))
    }
  }

  /// Returns once no fetch is under way or waiting, or the caller is cancelled; one kept for the connection counts only
  /// while a session serves, which may take it up, as one kept with none serving can't move.
  public nonisolated func settled() async {
    let (settles, settle) = AsyncStream<Void>.makeStream()
    guard let waiter = queue.withLock({ $0.wait(settled: { settle.finish() }) }) else {
      return
    }
    settle.onTermination = { [weak self] _ in
      self?.queue.withLock { $0.stopWaiting(waiter) }
    }
    for await _ in settles {}
  }

  /// Fetches what one session offers on its link, until it is cancelled, first taking up a fetch a link cut; then an
  /// offer waiting fails, as its number ends with the session.
  ///
  /// - Parameters:
  ///   - link: The session's link.
  ///   - session: The session's turn, from ``begin()``.
  func serve(_ link: Link, as session: Session) async {
    let (wakes, wake) = AsyncStream<Void>.makeStream(bufferingPolicy: .bufferingNewest(1))
    queue.withLock { $0.serve(wake: { wake.yield() }) }
    var waking = wakes.makeAsyncIterator()
    // A link that ended fetches nothing more: what was kept waits for the next session.
    while !Task.isCancelled, !link.hasEnded {
      switch queue.withLock({ $0.next() }) {
      case .resume(let held):
        begin(held.wanted, from: held.partial.written)
        let ended = await transfer(held, on: link)
        finish(held.wanted, ended, resumed: true, linkEnded: await Self.ended(link, after: ended, pause: pause))
      case .fetch(let wanted):
        begin(wanted, from: 0)
        let ended = await transfer(wanted, on: link)
        finish(wanted, ended, resumed: false, linkEnded: await Self.ended(link, after: ended, pause: pause))
      case nil:
        _ = await waking.next(isolation: #isolation)
      }
    }
    if let left = queue.withLock({ $0.ended(session) }) {
      left.dropped?.failDelivery()
      if let shown = left.shown {
        report(shown)
      }
    }
    settle()
  }

  // Whether the link went under a fetch its stream cut, given a moment to show it, as the connection's end follows its
  // streams' failure only by a moment: a fetch taken up whose stream failed first would otherwise be thrown away.
  private static func ended(
    _ link: Link,
    after stage: FetchReport.Stage,
    pause: @escaping @Sendable (Duration) async throws -> Void
  ) async -> Bool {
    guard case .paused = stage else {
      return link.hasEnded
    }
    return await link.ends(within: Transfers.linkEnding, pause: pause)
  }

  private func begin(_ wanted: FetchWanted, from taken: UInt64) {
    report(queue.withLock { $0.began(wanted, from: taken) })
  }

  // A fetch's run ended. Cut, it is kept as ``CutRule`` says, its card saying it waits for the connection; else it is
  // over, so.
  private func finish(_ wanted: FetchWanted, _ ended: FetchReport.Stage, resumed: Bool, linkEnded: Bool) {
    Log.files.notice("A fetch ended: \(ended.logged, privacy: .public)")
    let sessionEnding = Task.isCancelled || linkEnded
    let ((dropped, superseded, cancelled, asks), ask, settled) = queue.withLock {
      ($0.finished(ended, resumed: resumed, sessionEnding: sessionEnding), $0.ask, $0.isSettled)
    }
    dropped?.store.discard()
    if !ended.isPlaced {
      wanted.failDelivery()
    }
    // One a newer copy took the place of ends unseen: the newer one's card follows at once, and where nothing follows,
    // as text copied after took the place of the newer one, its own card goes.
    if !superseded {
      let shown: FetchReport.Stage = cancelled ? .ended(.failed(.cancelled)) : dropped == nil ? ended : .ended(.dropped)
      report(wanted.report(shown))
    } else if asks == nil, settled {
      report(nil)
    }
    if let asks {
      report(FetchReport(asks, stage: .asking, ask: ask))
    }
    settle()
  }

  // Those waiting for the fetches to settle go on, once nothing is under way or waiting.
  private nonisolated func settle() {
    for waiting in queue.withLock({ $0.settled() }) {
      waiting()
    }
  }
}
