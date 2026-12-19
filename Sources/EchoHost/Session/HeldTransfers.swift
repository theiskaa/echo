import EchoLink
import EchoWire

/// What this Mac keeps, one way, of transfers whose stream ended before their last word, for the same Mac to take up
/// on a later stream: at most one for each Mac, kept for ``holds`` from when it was handed over, and only for the offer
/// it began with. A transfer that starts that way from that Mac drops the one kept, and Stop or Forget drops it and the
/// one under way, so what that session hands over later is thrown away; once sharing stops, nothing is kept.
actor HeldTransfers<Held: Sendable> {
  /// What a session gets when a transfer starts, to say how it ended: only the newest transfer that way from its Mac
  /// may be kept, so one handed over after a newer began, or after Stop, is thrown away.
  struct Ticket: Sendable {
    fileprivate let key: KeyHash
    fileprivate let count: UInt64
  }

  /// What a resume finds.
  enum Found: Sendable {
    /// What was kept, now under way again, and the ticket its end is handed over with.
    case taken(held: Held, ticket: Ticket)
    /// Nothing that began with the resume's offer is kept, nor under way: the viewer may send it again.
    case gone
    /// It is still under way past the wait, the wait was given up, or the session may no longer take it: whatever it
    /// is stays as it is, and the viewer, told nothing, may come back for it.
    case left
  }

  // One kept transfer, the offer it began with, and the wait that throws it away.
  private struct Kept {
    let offer: FileOffer
    let held: Held
    let expiry: Task<Void, Never>
  }

  // One Mac's transfers that way: how many began, whether one is under way, what is kept, and who waits for it, by a
  // number each.
  private struct Slot {
    var count: UInt64 = 0
    var underWay = false
    var kept: Kept?
    var waiting: [Int: AsyncStream<Void>.Continuation] = [:]
  }

  /// How long a transfer is kept: as long as its viewer may come back for it (``ComeBack``).
  static var holds: Duration { ComeBack.within }
  /// How long a resume waits for a transfer still under way to be handed over: as long as its viewer keeps trying to
  /// come back (``ComeBack/tries``). A session still ending, or a drop still being placed, hands it over however slow
  /// it is, and nothing about it is lost meanwhile; only one that isn't held at all is gone at once. A drop refused as
  /// gone while its placement still went on would be sent again, and land twice, so one still under way once the wait
  /// is over is left, and never called gone.
  static var settling: Duration { ComeBack.tries }

  /// Whether nothing is kept or under way, for any Mac.
  var isEmpty: Bool {
    slots.values.allSatisfy { $0.kept == nil && !$0.underWay }
  }

  private let pause: @Sendable (Duration) async throws -> Void
  private let discard: @Sendable (Held) -> Void
  private var slots: [KeyHash: Slot] = [:]
  private var waiters = 0
  private var closed = false

  /// Keeps nothing yet.
  ///
  /// - Parameters:
  ///   - pause: Waits out ``holds`` and ``settling``; the service's clock.
  ///   - discard: Throws a kept transfer away.
  init(
    pause: @escaping @Sendable (Duration) async throws -> Void,
    discard: @escaping @Sendable (Held) -> Void
  ) {
    self.pause = pause
    self.discard = discard
  }

  /// A transfer that way from this Mac starts: what was kept from before is thrown away.
  ///
  /// - Parameter key: The Mac's key.
  /// - Returns: The ticket its end is handed over with.
  func begin(_ key: KeyHash) -> Ticket {
    var slot = slots[key] ?? Slot()
    slot.kept.map(throwAway)
    slot.kept = nil
    slot.count += 1
    slot.underWay = true
    slots[key] = slot
    return Ticket(key: key, count: slot.count)
  }

  /// A transfer that way from this Mac starts only while `starts` says so as it begins, asked here, in turn with what
  /// else the keeper is told, so a session handed over before it began never throws away what is held for the next.
  ///
  /// - Parameters:
  ///   - key: The Mac's key.
  ///   - starts: Whether the transfer may still start.
  /// - Returns: The ticket its end is handed over with; nil when it doesn't start, and what was kept stays.
  func begin(_ key: KeyHash, while starts: @Sendable () -> Bool) -> Ticket? {
    starts() ? begin(key) : nil
  }

  /// Takes up the transfer kept for this Mac when it began with this offer, waiting at most ``settling`` for one still
  /// under way to be handed over, however many times another resume took it up and handed it back meanwhile, and only
  /// until the task waiting is cancelled, as when a newer transfer came. Only while `takes` says so as it is taken,
  /// asked here, so a resume of a session handed over while it waited leaves it for the next.
  ///
  /// - Parameters:
  ///   - key: The Mac's key.
  ///   - offer: The offer the resume carries.
  ///   - takes: Whether the resume's session may still take it up; always, unless said.
  /// - Returns: What it finds: still under way is never taken for nothing kept.
  func take(_ key: KeyHash, offer: FileOffer, while takes: @Sendable () -> Bool = { true }) async -> Found {
    if slots[key]?.underWay == true {
      await settled(key)
    }
    guard takes(), !Task.isCancelled, slots[key]?.underWay != true else {
      return .left
    }
    guard var slot = slots[key], let kept = slot.kept, kept.offer == offer else {
      return .gone
    }
    kept.expiry.cancel()
    slot.kept = nil
    slot.count += 1
    slot.underWay = true
    slots[key] = slot
    return .taken(held: kept.held, ticket: Ticket(key: key, count: slot.count))
  }

  /// A transfer that began with a ticket ended: what is left of it is kept, when it is still the newest that way from
  /// its Mac and sharing goes on; else thrown away.
  ///
  /// - Parameters:
  ///   - ticket: Its ticket.
  ///   - kept: What is left of it to take up, and the offer it began with; nil when nothing is.
  func end(_ ticket: Ticket, keeping kept: (held: Held, offer: FileOffer)?) {
    guard var slot = slots[ticket.key], slot.count == ticket.count, !closed else {
      kept.map { discard($0.held) }
      return
    }
    slot.underWay = false
    settle(&slot)
    if let kept {
      let count = ticket.count
      // Unstructured: throws the transfer away once its time is up, unless it was taken up or dropped first, which
      // cancels it.
      let expiry = Task { [pause] in
        guard (try? await pause(Self.holds)) != nil else {
          return
        }
        self.expire(ticket.key, count)
      }
      slot.kept = Kept(offer: kept.offer, held: kept.held, expiry: expiry)
    }
    slots[ticket.key] = slot
  }

  /// Stop or Forget for this Mac: what it left is thrown away, and so is what the session ended now hands over.
  ///
  /// - Parameter key: The Mac's key.
  func drop(_ key: KeyHash) {
    guard var slot = slots[key] else {
      return
    }
    slot.kept.map(throwAway)
    slot.kept = nil
    slot.count += 1
    slot.underWay = false
    settle(&slot)
    slots[key] = slot
  }

  /// Sharing stopped: everything kept is thrown away, and nothing more is.
  func close() {
    closed = true
    for key in slots.keys {
      drop(key)
    }
  }

  private func expire(_ key: KeyHash, _ count: UInt64) {
    guard let kept = slots[key]?.kept, slots[key]?.count == count else {
      return
    }
    discard(kept.held)
    slots[key]?.kept = nil
  }

  // Those waiting for the transfer under way to be handed over look again.
  private func settle(_ slot: inout Slot) {
    for waiting in slot.waiting.values {
      waiting.yield()
    }
  }

  // Returns once no transfer is under way for this Mac, ``settling`` has passed since the wait began, or the task
  // waiting is cancelled, its place given up at once: one handed over and taken up again by another resume before
  // this one looked is waited for again, within the same time.
  private func settled(_ key: KeyHash) async {
    let (settles, settle) = AsyncStream<Void>.makeStream()
    waiters += 1
    let waiter = waiters
    slots[key]?.waiting[waiter] = settle
    let pause = pause
    // Unstructured: the wait's time, which ends it, cancelled once it ends otherwise.
    let deadline = Task {
      try? await pause(Self.settling)
      settle.finish()
    }
    for await _ in settles where slots[key]?.underWay != true {
      break
    }
    deadline.cancel()
    slots[key]?.waiting[waiter] = nil
  }

  private func throwAway(_ kept: Kept) {
    kept.expiry.cancel()
    discard(kept.held)
  }
}
