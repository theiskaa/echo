import EchoLink
import EchoWire
import Foundation
import Synchronization

// One transfer on a stream of its own: walked, offered or taken up, sent at the side pace, and let go.
extension Transfers {
  // Walks what was dropped and sends it from the start: how it ended and, once the other Mac was offered it, what a
  // later stream takes it up with. What the person asked to be kept goes so only to a Mac that keeps it, at no place;
  // otherwise as it would without the ask, but what is never to be placed doesn't go at all.
  func transfer(
    _ drop: FileDrop,
    _ shown: inout TransferReport,
    on link: Link
  ) async -> (FileEnd, TransferJob.Cut?) {
    let source = drop.source ?? source
    let walk = FileWalk(drop.files, source: source)
    shown.name = walk.roots.first ?? shown.name
    shown.linksLeftOut = walk.linksLeftOut
    shown.missed = drop.missed
    shown.bytes = walk.bytes
    if let unreadable = walk.unreadable {
      shown.name = unreadable
      return (.failed(.couldntRead), nil)
    }
    guard !walk.tooMany else {
      return (.refused(.tooManyItems), nil)
    }
    guard !isCancelled else {
      return (.failed(.cancelled), nil)
    }
    let keeps = queue.withLock { $0.keeps } == true
    guard keeps || !drop.placesNever else {
      return (.notKept, nil)
    }
    let kept = (drop.kept || drop.placesNever) && keeps
    guard
      let offer = FileOffer(
        purpose: kept ? .kept : drop.purpose,
        x: kept ? 0 : drop.x,
        y: kept ? 0 : drop.y,
        items: UInt32(walk.items.count),
        bytes: walk.bytes,
        name: shown.name
      )
    else {
      return (.failed(.couldntRead), nil)
    }
    shown.purpose = offer.purpose
    let cut = TransferJob.Cut(walk: walk, offer: offer, source: source)
    let placed = offer.purpose == .dropped ? drop.placed : nil
    return (await send(cut, resuming: false, placed: placed, holds: drop.holds, &shown, on: link), cut)
  }

  // Opens a stream and sends on it, from the start or taking up a drop the link cut, at the side pace, then lets the
  // stream go. A drop offered from the start lands where the other Mac shows as it reads the offer, so it is offered
  // only while `placed` says that is still the place it was let go at, and `holds` that what it was sent for still
  // holds, asked before the stream opens and again once it has, just before the offer; taken up, it keeps the place
  // the other Mac took then. One cancelled while its stream opened sends nothing on it. A drop offered at a place holds
  // a viewport of another display back from just before its last ask until its offer is answered, as the other Mac
  // places it on whichever display it shows as the offer comes, and the viewport goes on another lane.
  func send(
    _ job: TransferJob.Cut,
    resuming: Bool,
    placed: (@MainActor @Sendable () -> Bool)? = nil,
    holds: @MainActor @Sendable () -> Bool = { true },
    _ shown: inout TransferReport,
    on link: Link
  ) async -> FileEnd {
    if let withdrawn = await Self.withdrawn(placed: placed, holds: holds) {
      return withdrawn
    }
    let stream: SideStream<FileMessage>
    do {
      stream = try await link.openFileStream()
    } catch .notOpened {
      return .notOpened
    } catch {
      return .dropped
    }
    let atPlace = placed != nil
    holdDisplay(atPlace)
    defer { holdDisplay(false) }
    if let withdrawn = await Self.withdrawn(placed: placed, holds: holds) {
      await stream.end()
      return withdrawn
    }
    guard !isCancelled else {
      await stream.end()
      return .failed(.cancelled)
    }
    let total = job.walk.bytes
    let before =
      switch shown.stage {
      case .sending(let sent, _), .paused(let sent, _): sent
      case .reading, .ended: UInt64(0)
      }
    update(&shown, .sending(sent: before, of: total))
    let unreadableRoot = Mutex<String?>(nil)
    let end = await send(job, resuming: resuming, on: stream) { root in
      unreadableRoot.withLock { $0 = root }
    }
    // A file that couldn't be read is named by what was dropped that holds it, not by the first dropped.
    if let root = unreadableRoot.withLock({ $0 }) {
      shown.name = root
    }
    let (handed, over) = queue.withLock { $0.sending(now: elapsed()) }
    await stream.end()
    pacing.ended(end, handed: handed, of: total, over: over)
    return end
  }

  // The sending itself: the offer, or the word that takes the drop up, then its files as ``FileSending`` sends them.
  private func send(
    _ job: TransferJob.Cut,
    resuming: Bool,
    on stream: SideStream<FileMessage>,
    unreadable: @escaping @Sendable (String) -> Void
  ) async -> FileEnd {
    let total = job.walk.bytes
    let pause = pause
    let pace = pacing.begin(
      pause: pause,
      cancelled: { [weak self] in self?.isCancelled ?? true },
      elapsed: elapsed,
      quiet: quiet
    )
    let cancelling: (@escaping @Sendable () -> Void) -> Void = { [weak self] cancel in self?.cancelling(cancel) }
    let lingering: @Sendable () async -> Void = { [weak self] in
      self?.over()
      try? await pause(FileGrace.lingering)
    }
    let progress: @Sendable (UInt64) -> Void = { [weak self] sent in self?.sent(sent, of: total) }
    let opening: FileSending.Opening
    if resuming {
      let message = FileResume(offer: job.offer)
      do {
        try await stream.send(.resume(message))
      } catch {
        return .dropped
      }
      opening = .resume(message)
    } else {
      opening = .offer(job.offer)
    }
    return await FileSending.send(
      job.walk,
      opening: opening,
      on: stream,
      source: job.source,
      pace: pace,
      cancelling: cancelling,
      lingering: lingering,
      progress: progress,
      unreadable: unreadable,
      answered: { [weak self] in self?.holdDisplay(false) }
    )
  }

  // A drop's offer at a place waits for its answer from now, or no longer: once none does, the session may send a
  // viewport of another display it held back.
  private nonisolated func holdDisplay(_ held: Bool) {
    queue.withLock { $0.holdDisplay(held) }?()
  }

  // Tells the other Mac a drop it holds was cancelled while it waited for the connection, so it throws it away now,
  // and waits for it to end its side, for as long as it is given.
  func tell(_ offer: FileOffer, on link: Link) async {
    guard let stream = try? await link.openFileStream() else {
      return
    }
    try? await stream.send(.resume(FileResume(offer: offer)))
    try? await stream.send(.failed(.cancelled))
    try? await stream.finish()
    let pause = pause
    await withTaskGroup(of: Void.self) { group in
      group.addTask {
        while (try? await stream.next()) != nil {}
      }
      group.addTask {
        try? await pause(FileGrace.lingering)
      }
      await group.next()
      group.cancelAll()
    }
    await stream.end()
  }

  // Whether the link went under a transfer whose stream failed, given a moment to show it.
  static func ended(
    _ link: Link,
    after end: FileEnd,
    pause: @escaping @Sendable (Duration) async throws -> Void
  ) async -> Bool {
    switch end {
    case .cut, .unanswered, .dropped, .notOpened: await link.ends(within: linkEnding, pause: pause)
    case .landed, .refused, .failed, .displayChanged, .notKept, .notControlled: link.hasEnded
    }
  }

  // The transfer's sending is over, and the other Mac is given time to end its side, on the clock the side pace times
  // the transfer by.
  private nonisolated func over() {
    queue.withLock { $0.sendingOver(at: elapsed()) }
  }

  private nonisolated var isCancelled: Bool {
    queue.withLock { $0.isCancelled }
  }

  // A cancel that came before the transfer could be told is passed on at once.
  private nonisolated func cancelling(_ cancel: @escaping @Sendable () -> Void) {
    if queue.withLock({ $0.cancelling(cancel) }) {
      cancel()
    }
  }

  private nonisolated func sent(_ bytes: UInt64, of total: UInt64) {
    if let shown = queue.withLock({ $0.sent(bytes, of: total) }) {
      report(shown)
    }
  }

  // How a drop offered from the start ends before its offer: where it was let go is no longer shown, or what it was
  // sent for no longer holds; nil while it still goes.
  private static func withdrawn(
    placed: (@MainActor @Sendable () -> Bool)?,
    holds: @MainActor @Sendable () -> Bool
  ) async -> FileEnd? {
    if let placed, await !placed() {
      return .displayChanged
    }
    return await holds() ? nil : .failed(.cancelled)
  }
}
