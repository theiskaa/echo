import EchoWire
import Foundation
import Synchronization

/// The sender's side of one transfer: the offer, then on accept the steps ``FileMaking`` makes beside it, entries and
/// file bytes as they are or packed blocks, within the receiver's credit and at the side pace, then done, then what the
/// receiver says became of it. Credit and the pace count bytes on the wire; progress counts the files' own bytes. A
/// transfer the link cut is taken up by ``resume(_:as:on:source:pace:cancelling:lingering:progress:unreadable:)``.
public enum FileSending {
  /// The longest a sender waits on a receiver that says nothing: for its answer to the offer, for credit, and, with
  /// the time the files' bytes take at a slow disk's pace on top, for its answer to a resume or its last word. A
  /// receiver answers the offer at once, and gives credit as it writes, which at the slowest pace takes 4 s for the
  /// whole window.
  public static let quietLimit = Duration.seconds(30)
  // The slowest a receiver reads or places files, in bytes a second, a spinning disk's: it reads what it holds before
  // it answers a resume, and places what came before its last word.
  private static let slowestDisk = 100_000_000

  // How long a receiver may say nothing while it reads or places `bytes` of files.
  static func quietLimit(for bytes: UInt64) -> Duration {
    quietLimit + .seconds(Double(bytes) / Double(slowestDisk))
  }

  /// How the sender keeps to the side pace.
  public struct Pace: Sendable {
    /// The next piece's size, in bytes.
    public var piece: @Sendable () -> Int
    /// Bytes left; returns how long after them the next may follow, in nanoseconds.
    public var sent: @Sendable (Int) -> UInt64
    /// Waits this many nanoseconds; throws once the person cancelled the transfer.
    public var wait: @Sendable (UInt64) async throws -> Void
    /// The most bytes of entries and data that may sit unread now, within the credit window.
    public var unread: @Sendable () -> Int
    /// Whether the person cancelled, asked between pieces that need no wait.
    public var cancelled: @Sendable () -> Bool
    /// The pace's rate now, in bytes a second, which packing is judged against.
    public var rate: @Sendable () -> Int
    /// The time since the pace began, on the clock `wait` sleeps on: when each piece is due is counted on it.
    public var now: @Sendable () -> Duration
    /// Waits out ``FileSending/quietLimit``, how long the receiver may say nothing; never thrown for the person's
    /// cancel, which ends a wait on its own.
    public var quiet: @Sendable (Duration) async throws -> Void

    /// Creates a pace from its parts.
    ///
    /// - Parameters:
    ///   - piece: The next piece's size.
    ///   - sent: Counts bytes that left, and gives the wait after them.
    ///   - wait: Waits.
    ///   - unread: The most that may sit unread now; the whole window unless said.
    ///   - cancelled: Whether the person cancelled; never unless said.
    ///   - rate: The pace's rate; the side pace's first unless said.
    ///   - now: The time since the pace began; on the system's clock unless said.
    ///   - quiet: Waits out how long the receiver may say nothing; on the system's clock unless said.
    public init(
      piece: @escaping @Sendable () -> Int,
      sent: @escaping @Sendable (Int) -> UInt64,
      wait: @escaping @Sendable (UInt64) async throws -> Void,
      unread: @escaping @Sendable () -> Int = { FileCredit.window },
      cancelled: @escaping @Sendable () -> Bool = { false },
      rate: @escaping @Sendable () -> Int = { SidePace().bytesPerSecond },
      now: @escaping @Sendable () -> Duration = ContinuousClock.continuous.elapsed(),
      quiet: @escaping @Sendable (Duration) async throws -> Void = { duration in
        try await ContinuousClock.continuous.sleep(for: duration)
      }
    ) {
      self.piece = piece
      self.sent = sent
      self.wait = wait
      self.unread = unread
      self.cancelled = cancelled
      self.rate = rate
      self.now = now
      self.quiet = quiet
    }
  }

  // What the sender hears while it sends: the receiver's reply, the person cancelling, or a wait on the receiver that
  // heard nothing for the quiet limit, by the count it stood at.
  enum Heard {
    case reply(Reply)
    case cancelled
    case quiet(Int)
  }

  // Which of the transfer's tasks finished: the reader, the maker, the sender with how it ended, or the wait for the
  // receiver to end its direction once the transfer was over.
  private enum Finished {
    case read
    case made
    case sent(FileEnd)
    case lingered
    case watched
  }

  /// Sends a walk: what was dropped.
  ///
  /// The person cancels through `pace`'s wait, which throws, and through the call `cancelling` is handed, which wakes
  /// a sender waiting for credit; never by cancelling the task, which would end the stream before the other Mac is
  /// told. Cancelling the task, as the session ending does, cuts a transfer the other Mac took, to be taken up again,
  /// and drops one it hadn't.
  ///
  /// Once it is over, the receiver is given until `lingering` returns to read the last word and end its direction;
  /// then the stream is given up, so a receiver that never ends it can't hold the drops after it.
  ///
  /// - Parameters:
  ///   - walk: The entries.
  ///   - offer: The offer, which counts them.
  ///   - stream: The transfer's stream; the caller ends it after.
  ///   - source: Where files are read.
  ///   - pace: The side pace.
  ///   - cancelling: Handed the call that cancels this transfer; a cancel after done changes nothing.
  ///   - lingering: Waits as long as the receiver is given to end its direction once the transfer is over.
  ///   - progress: Told the bytes of files handed to the link so far; the pace is told the bytes on the wire.
  ///   - unreadable: Told the name of what was dropped that holds a file that couldn't be read, as the transfer fails.
  /// - Returns: How it ended.
  public static func send(
    _ walk: FileWalk,
    as offer: FileOffer,
    on stream: SideStream<FileMessage>,
    source: FileSource,
    pace: Pace,
    cancelling: (@escaping @Sendable () -> Void) -> Void,
    lingering: @escaping @Sendable () async -> Void,
    progress: @escaping @Sendable (_ handed: UInt64) -> Void,
    unreadable: @escaping @Sendable (_ root: String) -> Void = { _ in }
  ) async -> FileEnd {
    await send(
      walk,
      opening: .offer(offer),
      on: stream,
      source: source,
      pace: pace,
      cancelling: cancelling,
      lingering: lingering,
      progress: progress,
      unreadable: unreadable
    )
  }

  /// Takes up a transfer the link cut, on a stream that resumes it: once the receiver says where it stands, the walk
  /// goes on as ``send(_:as:on:source:pace:cancelling:lingering:progress:unreadable:)`` sends one, after the bytes
  /// the receiver holds when they prove to be the file's own, else from the start of that item. The viewer sent
  /// `resume` first: the caller, when that is this Mac.
  ///
  /// - Parameters:
  ///   - walk: The entries, as they were walked when the transfer began.
  ///   - resume: The resume, which names the offer the walk went as.
  ///   - stream: The stream that resumes it; the caller ends it after.
  ///   - source: Where files are read.
  ///   - pace: The side pace.
  ///   - cancelling: Handed the call that cancels this transfer; a cancel after done changes nothing.
  ///   - lingering: Waits as long as the receiver is given to end its direction once the transfer is over.
  ///   - progress: Told the bytes of files the receiver holds or was handed so far, from where it goes on.
  ///   - unreadable: Told the name of what was dropped that holds a file that couldn't be read, as the transfer fails.
  /// - Returns: How it ended: landed too when it had before the link went, and refused when the receiver holds nothing
  ///   of it or won't take it now.
  public static func resume(
    _ walk: FileWalk,
    as resume: FileResume,
    on stream: SideStream<FileMessage>,
    source: FileSource,
    pace: Pace,
    cancelling: (@escaping @Sendable () -> Void) -> Void,
    lingering: @escaping @Sendable () async -> Void,
    progress: @escaping @Sendable (_ handed: UInt64) -> Void,
    unreadable: @escaping @Sendable (_ root: String) -> Void = { _ in }
  ) async -> FileEnd {
    await send(
      walk,
      opening: .resume(resume),
      on: stream,
      source: source,
      pace: pace,
      cancelling: cancelling,
      lingering: lingering,
      progress: progress,
      unreadable: unreadable
    )
  }

  /// Sends a walk as `opening` says: with its offer, as
  /// ``send(_:as:on:source:pace:cancelling:lingering:progress:unreadable:)`` does, or taken up, as
  /// ``resume(_:as:on:source:pace:cancelling:lingering:progress:unreadable:)`` does.
  ///
  /// - Parameters:
  ///   - walk: The entries.
  ///   - opening: How the send opens.
  ///   - stream: The transfer's stream; the caller ends it after.
  ///   - source: Where files are read.
  ///   - pace: The side pace.
  ///   - cancelling: Handed the call that cancels this transfer; a cancel after done changes nothing.
  ///   - lingering: Waits as long as the receiver is given to end its direction once the transfer is over.
  ///   - progress: Told the bytes of files handed to the link so far, those the receiver holds included.
  ///   - unreadable: Told the name of what was dropped that holds a file that couldn't be read, as the transfer fails.
  ///   - answered: Told once the receiver's first answer came, or the person's cancel, or none came in time.
  /// - Returns: How it ended.
  public static func send(
    _ walk: FileWalk,
    opening: Opening,
    on stream: SideStream<FileMessage>,
    source: FileSource,
    pace: Pace,
    cancelling: (@escaping @Sendable () -> Void) -> Void,
    lingering: @escaping @Sendable () async -> Void,
    progress: @escaping @Sendable (_ handed: UInt64) -> Void,
    unreadable: @escaping @Sendable (_ root: String) -> Void = { _ in },
    answered: @Sendable () -> Void = {}
  ) async -> FileEnd {
    let parts = Parts(
      walk: walk,
      stream: stream,
      source: source,
      pace: pace,
      lingering: lingering,
      progress: progress,
      unreadable: unreadable
    )
    let cancel = Cancel()
    cancelling { cancel.cancel() }
    if case .offer(let offer) = opening {
      // A cancel that came before the offer leaves nothing of it, not even its name, to go: told, or only marked where
      // the pace looks, as the person's cancel is marked before it is told.
      guard !cancel.isCancelled, !pace.cancelled() else {
        return .failed(.cancelled)
      }
      do {
        try await stream.send(.offer(offer))
      } catch {
        return Reply.gone(taken: false)
      }
    }
    let heard = await answer(on: stream, cancel: cancel, within: opening.limit, quiet: pace.quiet)
    answered()
    switch opening.answered(heard, in: walk) {
    case .goes(let start):
      return await run(from: start, with: parts, cancel: cancel)
    case .ends(let end):
      return end
    case .fails(let failure):
      return await fail(failure, on: stream)
    }
  }

  // The receiver's answer to the offer, the person's cancel, or `limit` passing with no answer, whichever comes first:
  // a cancel never waits for an answer that may not come. A cancel is told to the other Mac before the read is cut, as
  // a cut read ends the stream.
  private static func answer(
    on stream: SideStream<FileMessage>,
    cancel: Cancel,
    within limit: Duration,
    quiet: @escaping @Sendable (Duration) async throws -> Void
  ) async -> Heard {
    let (cancels, cancelled) = AsyncStream<Void>.makeStream()
    cancel.listen { cancelled.yield() }
    return await withTaskGroup(of: Heard?.self) { group in
      group.addTask {
        .reply(await Reply.next(on: stream))
      }
      group.addTask {
        for await _ in cancels {
          return .cancelled
        }
        return nil
      }
      group.addTask {
        guard (try? await quiet(limit)) != nil else {
          return nil
        }
        return .quiet(0)
      }
      var first: Heard?
      while first == nil, let next = await group.next() {
        first = next
      }
      if case .cancelled? = first {
        try? await stream.send(.failed(.cancelled))
        try? await stream.finish()
      }
      group.cancelAll()
      return first ?? .reply(.ended)
    }
  }

  // The person's cancel, handed out once and passed on to whichever part of the transfer listens now; a part that
  // starts listening after it came hears it at once.
  private final class Cancel: Sendable {
    private let state = Mutex<(cancelled: Bool, listener: (@Sendable () -> Void)?)>((false, nil))

    func cancel() {
      let listener = state.withLock { state in
        state.cancelled = true
        return state.listener
      }
      listener?()
    }

    var isCancelled: Bool {
      state.withLock { $0.cancelled }
    }

    func listen(_ listener: @escaping @Sendable () -> Void) {
      let cancelled = state.withLock { state in
        state.listener = listener
        return state.cancelled
      }
      if cancelled {
        listener()
      }
    }
  }

  // What one transfer is sent with, whether it starts or is taken up.
  private struct Parts: Sendable {
    let walk: FileWalk
    let stream: SideStream<FileMessage>
    let source: FileSource
    let pace: Pace
    let lingering: @Sendable () async -> Void
    let progress: @Sendable (UInt64) -> Void
    let unreadable: @Sendable (String) -> Void
  }

  // One transfer's sending, once the receiver took it: the maker and the sender side by side, and the one reader of
  // the stream.
  private static func run(
    from start: FileMaking.Start?,
    with parts: Parts,
    cancel: Cancel
  ) async -> FileEnd {
    let (heard, hear) = AsyncStream<Heard>.makeStream()
    cancel.listen { hear.yield(.cancelled) }
    let watch = QuietWatch()
    // The receiver's last word, kept as it is read, so one read while the sender gives up on it still counts.
    let word = Mutex<FileEnd?>(nil)
    return await withTaskGroup(of: Finished.self) { group in
      // The one reader of the stream from here: credit, and the receiver's last word. Never cancelled while the
      // transfer runs, as a cancelled receive ends the stream: it ends as the receiver ends its direction, which it
      // does after its last word, or once it reads a failure.
      group.addTask {
        var reply = await Reply.next(on: parts.stream)
        while case .message(let message) = reply {
          watch.heard()
          switch message {
          case .landed(let landing): word.withLock { $0 = .landed(landing) }
          case .failed(let failure): word.withLock { $0 = .failed(failure) }
          default: break
          }
          hear.yield(.reply(reply))
          reply = await Reply.next(on: parts.stream)
        }
        hear.yield(.reply(reply))
        return .read
      }
      group.addTask {
        await watch.watch(pause: parts.pace.quiet) { hear.yield(.quiet($0)) }
        return .watched
      }
      // The maker packs beside the sender at utility priority: under the picture's and the input's queues, never at
      // background, where LZMA packed at a fifth of its speed.
      let ahead = FileAhead()
      group.addTask(priority: .utility) {
        var maker = ahead.maker()
        var making = FileMaking(
          parts.walk,
          source: parts.source,
          rate: parts.pace.rate,
          now: parts.pace.now,
          from: start
        )
        let tally = await making.make(into: &maker)
        Log.files.notice("Files packed: \(tally.line, privacy: .public)")
        return .made
      }
      group.addTask {
        var sender = Sender(
          stream: parts.stream,
          heard: heard.makeAsyncIterator(),
          watch: watch,
          placing: quietLimit(for: parts.walk.bytes),
          pace: parts.pace,
          progress: parts.progress,
          unreadable: parts.unreadable
        )
        let end = await sender.send(ahead.taker())
        ahead.close()
        Log.files.notice("Files timed, sending \(sender.times.sending, privacy: .public)")
        return .sent(end)
      }
      let end = await end(of: &group, lingering: parts.lingering)
      hear.finish()
      // Sent whole, the receiver's word says what became of it; cut before, only a failure it already said does.
      switch (end, word.withLock { $0 }) {
      case (.unanswered, let late?):
        return late
      case (.cut, .failed(let failure)?):
        return .failed(failure)
      default:
        return end
      }
    }
  }

  // Waits the transfer's tasks out: once the sender has its end, the reader is given until `lingering` returns to end
  // too, and then whatever still runs is stopped.
  private static func end(
    of group: inout TaskGroup<Finished>,
    lingering: @escaping @Sendable () async -> Void
  ) async -> FileEnd {
    var end: FileEnd?
    var read = false
    for await finished in group {
      switch finished {
      case .read:
        read = true
        if end != nil {
          group.cancelAll()
        }
      case .sent(let sent):
        end = sent
        if read {
          group.cancelAll()
        } else {
          group.addTask {
            await lingering()
            return .lingered
          }
        }
      case .lingered:
        group.cancelAll()
      case .made, .watched:
        continue
      }
    }
    return end ?? .cut
  }

  // Tells the other Mac the transfer failed, and ends this Mac's direction; nothing more is read.
  static func fail(_ failure: FileFailure, on stream: SideStream<FileMessage>) async -> FileEnd {
    try? await stream.send(.failed(failure))
    try? await stream.finish()
    return .failed(failure)
  }
}
