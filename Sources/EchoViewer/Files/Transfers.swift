import EchoLink
import EchoWire
import Foundation
import Synchronization

/// The files the person drops on the picture, or pastes, in one visit, sent one transfer at a time, a later one waiting
/// its turn, at the side pace the visit's clock probes set. A drop the link cuts waits, with those behind it, and goes
/// on from where it stopped on the visit's next session, as ``CutRule`` says, as do files the other Mac took to keep;
/// a paste cut, waiting as a session ends, or made while none serves fails. A paste is pasted by the other Mac itself
/// once it is whole there, so nothing here waits for it. What still waits when the visit is over fails then.
public actor Transfers {
  // How long a link whose stream failed is given to show it ended: Network marks the connection failed as it fails
  // its streams, within milliseconds, so this only bounds the wait when the other Mac ended the stream alone.
  static let linkEnding = Duration.milliseconds(500)

  // A transfer taken from the start again, as one the other Mac no longer held, goes from the start this many times at
  // most on one session, so a Mac that keeps taking it and losing it can't make it go for ever.
  static let restarts = 1
  // A transfer whose taking up met no answer this many times while its session went on, as the other Mac was still
  // placing it, ends without word of how it went, so it never holds those behind it for good.
  static let silences = 2

  let source: FileSource
  let report: @Sendable (TransferReport) -> Void
  let pause: @Sendable (Duration) async throws -> Void
  // Waits out how long the other Mac may say nothing about a transfer.
  let quiet: @Sendable (Duration) async throws -> Void
  // Time on the clock the pace sleeps on, which each transfer is timed by.
  let elapsed: @Sendable () -> Duration
  let pacing = SidePacing()
  let queue: Mutex<TransferQueue>

  /// Creates the visit's transfers, none yet.
  ///
  /// - Parameters:
  ///   - source: Where dropped files are read.
  ///   - clock: What the waits between pieces, at the pace, and for the other Mac's answer sleep on, each on its own,
  ///     and what each transfer is timed by.
  ///   - awaitsDisplay: Whether a drop let go at a place waits, on each session, until ``displayKnown()``; it goes in
  ///     its turn unless said.
  ///   - holdsFailed: Whether a drop that failed and may go again is held with its files until it is taken
  ///     (``takeFailed()``) or let go; not unless said.
  ///   - report: Told every change of the transfer under way, on no particular thread.
  public init(
    source: FileSource = .disk,
    clock: any Clock<Duration> = ContinuousClock(),
    awaitsDisplay: Bool = false,
    holdsFailed: Bool = false,
    report: @escaping @Sendable (TransferReport) -> Void
  ) {
    self.init(
      source: source,
      pause: { try await clock.sleep(for: $0) },
      quiet: { try await clock.sleep(for: $0) },
      elapsed: clock.elapsed(),
      awaitsDisplay: awaitsDisplay,
      holdsFailed: holdsFailed,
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
  ///   - awaitsDisplay: Whether a drop let go at a place waits, on each session, until ``displayKnown()``.
  ///   - holdsFailed: Whether a drop that failed and may go again is held until it is taken or let go.
  ///   - report: Told every change of the transfer under way, on no particular thread.
  init(
    source: FileSource,
    pause: @escaping @Sendable (Duration) async throws -> Void,
    quiet: @escaping @Sendable (Duration) async throws -> Void,
    elapsed: @escaping @Sendable () -> Duration,
    awaitsDisplay: Bool = false,
    holdsFailed: Bool = false,
    report: @escaping @Sendable (TransferReport) -> Void
  ) {
    queue = Mutex(TransferQueue(awaitsDisplay: awaitsDisplay, holdsFailed: holdsFailed))
    self.source = source
    self.pause = pause
    self.quiet = quiet
    self.elapsed = elapsed
    self.report = report
  }

  /// Sends dropped files once those before them have gone.
  public nonisolated func add(_ drop: FileDrop) {
    guard let (wake, current) = queue.withLock({ $0.add(drop) }) else {
      end(TransferJob(drop: drop), .dropped, waited: true)
      // A drop waiting for the connection shows again, as the end took the card.
      if let paused = queue.withLock({ $0.showPaused() }) {
        report(paused)
      }
      return
    }
    if let current {
      report(current)
    }
    wake?()
  }

  /// Sends files copied here as a paste, once the transfers before it have gone; the other Mac pastes them once they
  /// are whole there, or keeps them when asked and it keeps files sent so.
  ///
  /// - Parameters:
  ///   - files: The files and folders.
  ///   - number: The number of the ⌘V it is sent for, which its card carries; nil unless said.
  ///   - kept: Whether the person asked for them to be kept rather than pasted; not unless said.
  ///   - finished: Called once its transfer is over, however it went; nothing unless said.
  public nonisolated func paste(
    _ files: [URL],
    number: Int? = nil,
    kept: Bool = false,
    finished: @escaping @Sendable () -> Void = {}
  ) {
    var drop = FileDrop(files: files, x: 0, y: 0, purpose: .pastedFiles, finished: finished)
    drop.paste = number
    drop.kept = kept
    add(drop)
  }

  /// Sends a picture copied here as a paste, read from memory, as ``paste(_:number:kept:finished:)`` sends files.
  ///
  /// - Parameters:
  ///   - picture: The picture's bytes, in the form it was copied in.
  ///   - name: The name it goes by while it goes.
  ///   - number: The number of the ⌘V it is sent for, which its card carries; nil unless said.
  public nonisolated func paste(picture: Data, named name: String, number: Int? = nil) {
    let url = URL(filePath: "/")
      .appending(path: name, directoryHint: .notDirectory)
    var drop = FileDrop(files: [url], x: 0, y: 0, purpose: .pastedPicture, source: .bytes(picture, at: url))
    drop.paste = number
    add(drop)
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

  /// Every paste waiting fails, and the one under way is cancelled, if cancelling still changes anything, as the person
  /// let go: none of them lands over what was copied there since. Drops go on.
  public nonisolated func dropPastes() {
    let (pastes, cancel, current) = queue.withLock { $0.droppedPastes() }
    // The sender is told first, before the pastes that waited are ended.
    cancel?()
    for job in pastes {
      end(job, .failed(.cancelled), waited: true)
    }
    if !pastes.isEmpty, let current {
      report(current)
    }
  }

  /// The drop that failed and is held to go again; nil when none is.
  public nonisolated var failed: FileDrop? {
    queue.withLock { $0.failed }
  }

  /// The drop that failed and is held to go again, taken from those held, to be added anew.
  ///
  /// - Returns: The drop; nil when none is held.
  public nonisolated func takeFailed() -> FileDrop? {
    queue.withLock { $0.takeFailed() }
  }

  /// The drop held to go again never does: its files are let go.
  public nonisolated func letGoFailed() {
    if let drop = takeFailed() {
      drop.finished()
    }
  }

  /// The visit is over: whatever waits, for its turn or for the connection, fails, as the link went, and what was held
  /// to go again is let go.
  public nonisolated func close() {
    for job in queue.withLock({ $0.closed() }) {
      end(job, .dropped)
    }
    // Last, as nothing is held once the queue is closed.
    letGoFailed()
  }

  /// A clock probe came back, which sets the pace.
  ///
  /// - Parameters:
  ///   - roundTrip: Its round trip, without the time the other Mac held it.
  ///   - at: When it came back, in host time.
  public nonisolated func heard(_ roundTrip: Duration, at: UInt64) {
    pacing.heard(roundTrip, at: at)
  }

  /// Whether a paste's bytes are on their way now, sent at the pace: they queue ahead of the clock probes on a slow
  /// link, so the link may seem silent while they go, and a paste the link cuts is never taken up again, as a drop is.
  nonisolated var isSendingPaste: Bool {
    pacing.isSending && queue.withLock { $0.sendsPaste }
  }

  /// Whether a session serves now, so a paste may go.
  nonisolated var isServing: Bool {
    queue.withLock { $0.serving }
  }

  /// Whether the other Mac on the session now keeps files sent to be kept: not known as each session begins, until
  /// it answers the ask or shows it never will. Files asked to be kept wait until it is known.
  ///
  /// - Parameter keeps: Whether it does; nil while not known.
  public nonisolated func otherMacKeeps(_ keeps: Bool?) {
    queue.withLock { $0.knowsKeeping(keeps) }?()
  }

  /// The visit knows which display the session shows: a drop let go at a place may be offered from now, until the
  /// session ends, as only then can it be told whether that place is still shown.
  public nonisolated func displayKnown() {
    queue.withLock { $0.knowsPlaces() }?()
  }

  /// Whether a drop's offer at a place waits for the other Mac's answer, which places it on whichever display it shows
  /// as the offer comes: no viewport of another display goes meanwhile.
  nonisolated var holdsDisplay: Bool {
    queue.withLock { $0.holdsDisplay }
  }

  /// Sends what is dropped on the link of one session, until it is cancelled or its link ends: first the word that a
  /// drop the last link cut was cancelled, if one was, which waits up to the other Mac's lingering; then a drop the
  /// last link cut, taken up where it stopped. Then pastes still waiting fail, as one landing late could overwrite a
  /// newer copy on the other Mac; drops wait for the next session.
  ///
  /// - Parameters:
  ///   - link: The session's link.
  ///   - answered: Told once a drop's offer at a place no longer waits for its answer, so a viewport of another
  ///     display held back meanwhile may go.
  func serve(_ link: Link, answered: @escaping @Sendable () -> Void = {}) async {
    let (wakes, wake) = AsyncStream<Void>.makeStream(bufferingPolicy: .bufferingNewest(1))
    if let cancelled = queue.withLock({ $0.serve(wake: { wake.yield() }, answered: answered) }) {
      await tell(cancelled, on: link)
    }
    var waking = wakes.makeAsyncIterator()
    // A link that ended sends nothing more: what was kept waits for the next session, in order.
    while !Task.isCancelled, !link.hasEnded {
      guard let job = queue.withLock({ $0.next() }) else {
        _ = await waking.next(isolation: #isolation)
        continue
      }
      // Its card takes the place of the one that failed.
      letGoFailed()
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

  // Sends a job, from the start or taken up, and does what ``CutRule`` says once its stream ended: on this session at
  // once, or kept for the next.
  private func run(_ job: TransferJob, on link: Link, again: Bool = false) async {
    var job = job
    var shown = job.report
    start(&shown, again: again)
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
    job.mayHaveLanded = CutRule.mayHaveLanded(after: end, resuming: resuming, before: job.mayHaveLanded)
    let linkEnded = await Self.ended(link, after: end, pause: pause)
    let sessionEnding = Task.isCancelled || linkEnded
    var next = CutRule.next(
      after: end,
      resumable: job.isResumable,
      resuming: resuming,
      sessionEnding: sessionEnding,
      mayHaveLanded: job.mayHaveLanded
    )
    if resuming, end == .dropped, !sessionEnding {
      job.silences += 1
    }
    // A cancel the link cut short still ends it: nothing cancelled goes again; nor does one already sent from the start
    // again as often as it may be, nor a paste, even one to be kept, on a later session, where it could go as a paste.
    // One whose taking up keeps meeting no answer stops being taken up, and ends without word of how it went.
    if next != .end(end), queue.withLock({ [cut = job.cut] in $0.cancelledRun(cut: cut) }) {
      next = .end(.failed(.cancelled))
    } else if next == .keep(resuming: false), job.drop.purpose != .dropped {
      next = .end(end)
    } else if next == .sendAgain, job.restarts >= Self.restarts {
      next = .end(.dropped)
    } else if next == .keep(resuming: true), job.silences >= Self.silences {
      next = .end(.unanswered)
    }
    job.shown = shown
    switch next {
    case .end(let end):
      shown.sendsAgain = queue.withLock { [drop = job.drop] in $0.holds(drop, after: end) }
      update(&shown, .ended(end))
      if !shown.sendsAgain {
        job.drop.finished()
      }
    case .keep(let resumes):
      job.cut = resumes ? job.cut : nil
      job.restarts = 0
      keep(job, &shown)
    case .resumeNow:
      await run(job, on: link, again: true)
    case .sendAgain:
      job.cut = nil
      job.restarts += 1
      // Sent afresh, a drop is offered at its place only once the display the session shows is known, and one to be
      // kept only once the session knows whether the other Mac keeps it.
      guard queue.withLock({ $0.mayOfferAfresh(job) }) else {
        keep(job, &shown)
        return
      }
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
    switch queue.withLock({ [job, shown] in $0.keep(job, shown: shown) }) {
    case .waits(let card):
      report(card)
    case .ends(let ended):
      end(job, ended)
    }
  }

  // Ends a job that never runs again: its card, and its copies. One that only waited leaves the card under way as it
  // is.
  private nonisolated func end(_ job: TransferJob, _ end: FileEnd, waited: Bool = false) {
    var shown = job.report
    shown.stage = .ended(end)
    report(queue.withLock { [shown] in $0.ended(shown, waited: waited) })
    job.drop.finished()
  }

  // A run of a transfer, which became the one under way as it was taken, or runs again, keeping a cancel that came
  // meanwhile. One that had got somewhere keeps its card, which says how far, until it sends again.
  private func start(_ shown: inout TransferReport, again: Bool) {
    if again {
      queue.withLock { $0.again() }
    }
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
