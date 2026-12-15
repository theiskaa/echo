import EchoLink
import EchoWire
import Foundation
import Synchronization

// One transfer on a stream of its own: walked, offered or taken up, sent at the side pace, and let go.
extension Transfers {
  // Walks what was dropped and sends it from the start: how it ended and, once the other Mac was offered it, what a
  // later stream takes it up with.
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
    guard
      let offer = FileOffer(
        purpose: drop.purpose,
        x: drop.x,
        y: drop.y,
        items: UInt32(walk.items.count),
        bytes: walk.bytes,
        name: shown.name
      )
    else {
      return (.failed(.couldntRead), nil)
    }
    let cut = TransferJob.Cut(walk: walk, offer: offer, source: source)
    return (await send(cut, resuming: false, &shown, on: link), cut)
  }

  // Opens a stream and sends on it, from the start or taking up a drop the link cut, at the side pace, then lets the
  // stream go.
  func send(
    _ job: TransferJob.Cut,
    resuming: Bool,
    _ shown: inout TransferReport,
    on link: Link
  ) async -> FileEnd {
    let stream: SideStream<FileMessage>
    do {
      stream = try await link.openFileStream()
    } catch .notOpened {
      return .notOpened
    } catch {
      return .dropped
    }
    let total = job.walk.bytes
    let before =
      switch shown.stage {
      case .sending(let sent, _), .paused(let sent, _): sent
      case .reading, .ended: UInt64(0)
      }
    update(&shown, .sending(sent: before, of: total))
    let unreadableRoot = Mutex<String?>(nil)
    let end = await send(job, resuming: resuming, on: stream) { root in unreadableRoot.withLock { $0 = root } }
    // A file that couldn't be read is named by what was dropped that holds it, not by the first dropped.
    if let root = unreadableRoot.withLock({ $0 }) {
      shown.name = root
    }
    let (handed, over) = queue.withLock { $0.sending(now: .now) }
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
    guard resuming else {
      return await FileSending.send(
        job.walk,
        as: job.offer,
        on: stream,
        source: job.source,
        pace: pace,
        cancelling: cancelling,
        lingering: lingering,
        progress: progress,
        unreadable: unreadable
      )
    }
    let message = FileResume(offer: job.offer)
    do {
      try await stream.send(.resume(message))
    } catch {
      return .dropped
    }
    return await FileSending.resume(
      job.walk,
      as: message,
      on: stream,
      source: job.source,
      pace: pace,
      cancelling: cancelling,
      lingering: lingering,
      progress: progress,
      unreadable: unreadable
    )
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
    case .cut, .dropped, .notOpened: await link.ends(within: linkEnding, pause: pause)
    case .landed, .refused, .failed: link.hasEnded
    }
  }

  // The transfer's sending is over, and the other Mac is given time to end its side. The time is the continuous
  // clock's, not the one given, as the side pace times a transfer on it for the log.
  private nonisolated func over() {
    queue.withLock { $0.sendingOver(at: .now) }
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
}
