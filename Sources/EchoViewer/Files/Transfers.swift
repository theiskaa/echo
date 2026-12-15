import EchoLink
import EchoWire
import Foundation
import Synchronization

/// The files the person drops on the picture, or pastes, in one visit, sent one transfer at a time, a later one waiting
/// its turn, at the side pace the visit's clock probes set. A drop the link cuts waits, with those behind it, and goes
/// on from where it stopped on the visit's next session, as ``CutRule`` says; a paste cut, waiting as a session ends,
/// or made while none serves fails. What still waits when the visit is over fails then.
public actor Transfers {
  // How long the other Mac is given to end its side once a transfer is over: what it may still have to read is at
  // most the credit window, 256 KiB, which the slowest pace, 64 KB/s, sends in 4 s.
  static let lingering = Duration.seconds(10)
  // How long a link whose stream failed is given to show it ended: Network marks the connection failed as it fails
  // its streams, within milliseconds, so this only bounds the wait when the other Mac ended the stream alone.
  static let linkEnding = Duration.milliseconds(500)

  // A transfer taken from the start again, as one the other Mac no longer held, goes from the start this many times at
  // most on one session, so a Mac that keeps taking it and losing it can't make it go for ever.
  static let restarts = 1

  let source: FileSource
  let report: @Sendable (TransferReport) -> Void
  let pause: @Sendable (Duration) async throws -> Void
  // Waits out how long the other Mac may say nothing about a transfer.
  let quiet: @Sendable (Duration) async throws -> Void
  // Time on the clock the pace sleeps on, which each transfer is timed by.
  let elapsed: @Sendable () -> Duration
  let pacing = SidePacing()
  let queue = Mutex(TransferQueue())

  /// Creates the visit's transfers, none yet.
  ///
  /// - Parameters:
  ///   - source: Where dropped files are read.
  ///   - clock: What the waits between pieces, at the pace, and for the other Mac's answer sleep on, each on its own,
  ///     and what each transfer is timed by.
  ///   - report: Told every change of the transfer under way, on no particular thread.
  public init(
    source: FileSource = .disk,
    clock: any Clock<Duration> = ContinuousClock(),
    report: @escaping @Sendable (TransferReport) -> Void
  ) {
    self.init(
      source: source,
      pause: { try await clock.sleep(for: $0) },
      quiet: { try await clock.sleep(for: $0) },
      elapsed: clock.elapsed(),
      report: report
    )
  }

  /// Creates the visit's transfers, none yet, with each use of the clock given on its own.
  ///
  /// - Parameters:
  ///   - source: Where dropped files are read.
  ///   - pause: Waits between pieces at the pace.
  ///   - quiet: Waits out how long the other Mac may say nothing.
  ///   - elapsed: Time on the clock `pause` sleeps on, which each transfer is timed by.
  ///   - report: Told every change of the transfer under way, on no particular thread.
  init(
    source: FileSource,
    pause: @escaping @Sendable (Duration) async throws -> Void,
    quiet: @escaping @Sendable (Duration) async throws -> Void,
    elapsed: @escaping @Sendable () -> Duration,
    report: @escaping @Sendable (TransferReport) -> Void
  ) {
    self.source = source
    self.pause = pause
    self.quiet = quiet
    self.elapsed = elapsed
    self.report = report
  }

  /// Sends dropped files once those before them have gone.
  public nonisolated func add(_ drop: FileDrop) {
    guard let (wake, current) = queue.withLock({ $0.add(drop) }) else {
      end(TransferJob(drop: drop), .dropped)
      return
    }
    if let current {
      report(current)
    }
    wake?()
  }

  /// Sends files copied here as a paste, once the transfers before it have gone, and waits for them to be on the other
  /// Mac's clipboard, for at most ``PasteHold/patience``.
  ///
  /// - Parameter files: The files and folders.
  /// - Returns: How the hold ended, which says whether the ⌘V follows.
  public nonisolated func paste(_ files: [URL]) async -> PasteHold.Step {
    await paste(FileDrop(files: files, x: 0, y: 0, purpose: .pastedFiles))
  }

  /// Sends a picture copied here as a paste, read from memory, as ``paste(_:)`` sends files.
  ///
  /// - Parameters:
  ///   - picture: The picture's PNG bytes.
  ///   - name: The name it goes by while it goes.
  /// - Returns: How the hold ended, which says whether the ⌘V follows.
  public nonisolated func paste(picture: Data, named name: String) async -> PasteHold.Step {
    let url = URL(filePath: "/")
      .appending(path: name, directoryHint: .notDirectory)
    return await paste(FileDrop(files: [url], x: 0, y: 0, purpose: .pastedPicture, source: .bytes(picture, at: url)))
  }

  /// Cancels the transfer under way, if cancelling still changes anything, or the one waiting for the connection, whose
  /// other half the other Mac is told to throw away once it is back; those waiting behind it go on.
  public nonisolated func cancel() {
    switch queue.withLock({ $0.cancelled() }) {
    case .waiting(let job):
      end(job, .failed(.cancelled))
    case .underWay(let cancel):
      cancel?()
    case .nothing:
      break
    }
  }

  /// The visit is over: whatever waits, for its turn or for the connection, fails, as the link went.
  public nonisolated func close() {
    for job in queue.withLock({ $0.closed() }) {
      end(job, .dropped)
    }
  }

  /// A clock probe came back, which sets the pace.
  ///
  /// - Parameters:
  ///   - roundTrip: Its round trip, without the time the other Mac held it.
  ///   - at: When it came back, in host time.
  public nonisolated func heard(_ roundTrip: Duration, at: UInt64) {
    pacing.heard(roundTrip, at: at)
  }

  /// Whether a session serves now, so a paste may go.
  nonisolated var isServing: Bool {
    queue.withLock { $0.serving }
  }

  /// Sends what is dropped on the link of one session, until it is cancelled or its link ends: first the word that a
  /// drop the last link cut was cancelled, if one was, which waits up to the other Mac's lingering; then a drop the
  /// last link cut, taken up where it stopped. Then pastes still waiting fail, as one landing late could overwrite a
  /// newer copy on the other Mac; drops wait for the next session.
  ///
  /// - Parameter link: The session's link.
  func serve(_ link: Link) async {
    let (wakes, wake) = AsyncStream<Void>.makeStream(bufferingPolicy: .bufferingNewest(1))
    if let cancelled = queue.withLock({ $0.serve(wake: { wake.yield() }) }) {
      await tell(cancelled, on: link)
    }
    var waking = wakes.makeAsyncIterator()
    // A link that ended sends nothing more: what was kept waits for the next session, in order.
    while !Task.isCancelled, !link.hasEnded {
      guard let job = queue.withLock({ $0.next() }) else {
        _ = await waking.next(isolation: #isolation)
        continue
      }
      await run(job, on: link)
    }
    let pastes = queue.withLock { $0.stopServing() }
    for job in pastes {
      end(job, .dropped)
    }
    // A drop waiting for the connection shows again, as a paste's end took the card.
    if !pastes.isEmpty, let paused = queue.withLock({ $0.showPaused() }) {
      report(paused)
    }
  }

  private nonisolated func paste(_ drop: FileDrop) async -> PasteHold.Step {
    let (told, tell) = AsyncStream<PasteHold.Step>.makeStream(bufferingPolicy: .bufferingNewest(1))
    let number = queue.withLock { queue in
      queue.hold { step in
        if let step {
          tell.yield(step)
        }
        tell.finish()
      }
    }
    var drop = drop
    drop.hold = number
    add(drop)
    // Whichever comes first: the transfer's end, or the patience running out.
    return await withTaskGroup(of: PasteHold.Step?.self) { group in
      group.addTask { [pause] in
        try? await pause(PasteHold.patience)
        return self.ranOut(number)
      }
      group.addTask {
        for await step in told {
          return step
        }
        return nil
      }
      var step = PasteHold.Step.missed
      for await ended in group {
        if let ended {
          step = ended
          break
        }
      }
      group.cancelAll()
      return step
    }
  }

  // The paste's patience ran out before its transfer ended: the input it held goes on, and its chip shows from now.
  private nonisolated func ranOut(_ number: Int) -> PasteHold.Step? {
    let (step, shown) = queue.withLock { $0.ranOut(number) }
    if let shown {
      report(shown)
    }
    return step
  }

  // A paste's transfer ended: so does its hold, unless the patience ran out first, and the paste waiting is told.
  private nonisolated func settle(_ drop: FileDrop, _ end: FileEnd) -> PasteHold? {
    guard let (hold, tell) = queue.withLock({ $0.settle(drop, end) }) else {
      return nil
    }
    tell()
    return hold
  }

  // Sends a job, from the start or taken up, and does what ``CutRule`` says once its stream ended: on this session at
  // once, or kept for the next.
  private func run(_ job: TransferJob, on link: Link, again: Bool = false) async {
    var job = job
    var shown = job.report
    start(&shown, holding: job.drop.hold, again: again)
    let resuming = job.cut != nil
    let end: FileEnd
    if let cut = job.cut {
      end = await send(cut, resuming: true, &shown, on: link)
    } else {
      (end, job.cut) = await transfer(job.drop, &shown, on: link)
    }
    // The card as last shown, which the sender's progress moved on from the one it began with.
    if let latest = queue.withLock({ $0.stage }) {
      shown.stage = latest
    }
    let linkEnded = await Self.ended(link, after: end, pause: pause)
    var next = CutRule.next(
      after: end,
      resumable: job.drop.purpose == .dropped,
      resuming: resuming,
      sessionEnding: Task.isCancelled || linkEnded
    )
    // A cancel the link cut short still ends it: nothing cancelled goes again; nor does one already sent from the start
    // again as often as it may be.
    if next != .end(end), queue.withLock({ [cut = job.cut] in $0.cancelledRun(cut: cut) }) {
      next = .end(.failed(.cancelled))
    } else if next == .sendAgain, job.restarts >= Self.restarts {
      next = .end(.dropped)
    }
    job.shown = shown
    switch next {
    case .end(let end):
      shown.hold = settle(job.drop, end)
      update(&shown, .ended(end))
      job.drop.finished()
    case .keep(let resumes):
      job.cut = resumes ? job.cut : nil
      job.restarts = 0
      keep(job, &shown)
    case .resumeNow:
      await run(job, on: link, again: true)
    case .sendAgain:
      job.cut = nil
      job.restarts += 1
      await run(job, on: link, again: true)
    }
  }

  // Keeps a job to go first once a session serves again, its card saying it waits for the connection where it stood;
  // once the visit is over, it ends instead.
  private func keep(_ job: TransferJob, _ shown: inout TransferReport) {
    var job = job
    let (sent, total) =
      switch shown.stage {
      case .sending(let sent, let total), .paused(let sent, let total): (sent, total)
      case .reading, .ended: (0, shown.bytes)
      }
    shown.stage = .paused(sent: sent, of: total)
    job.shown = shown
    if let ended = queue.withLock({ [job, shown] in $0.keep(job, shown: shown) }) {
      end(job, ended)
      return
    }
    report(shown)
  }

  // Ends a job that never runs again: its card, its paste's hold, and its copies.
  private nonisolated func end(_ job: TransferJob, _ end: FileEnd) {
    var shown = job.report
    shown.stage = .ended(end)
    shown.hold = settle(job.drop, end)
    shown.waiting = queue.withLock { $0.ended() }
    report(shown)
    job.drop.finished()
  }

  // A new run of a transfer: nothing cancelled yet, and the paste it is, if it is one. One that had got somewhere
  // keeps its card, which says how far, until it sends again.
  private func start(_ shown: inout TransferReport, holding: Int?, again: Bool) {
    queue.withLock { $0.start(holding: holding, again: again) }
    guard case .reading = shown.stage else {
      return
    }
    update(&shown, .reading)
  }

  func update(_ shown: inout TransferReport, _ stage: TransferReport.Stage) {
    shown.stage = stage
    shown = queue.withLock { [shown] in $0.show(shown) }
    report(shown)
  }
}
