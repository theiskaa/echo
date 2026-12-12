import EchoWire
import Foundation

/// The sender's side of one transfer: the offer, then on accept the steps ``FileMaking`` makes beside it, entries and
/// file bytes as they are or packed blocks, within the receiver's credit and at the side pace, then done, then what the
/// receiver says became of it. Credit and the pace count bytes on the wire; progress counts the files' own bytes. A
/// transfer the link cut is taken up by ``resume(_:as:on:source:pace:cancelling:lingering:progress:)``.
public enum FileSending {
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
    public init(
      piece: @escaping @Sendable () -> Int,
      sent: @escaping @Sendable (Int) -> UInt64,
      wait: @escaping @Sendable (UInt64) async throws -> Void,
      unread: @escaping @Sendable () -> Int = { FileCredit.window },
      cancelled: @escaping @Sendable () -> Bool = { false },
      rate: @escaping @Sendable () -> Int = { SidePace().bytesPerSecond },
      now: @escaping @Sendable () -> Duration = ContinuousClock.continuous.elapsed()
    ) {
      self.piece = piece
      self.sent = sent
      self.wait = wait
      self.unread = unread
      self.cancelled = cancelled
      self.rate = rate
      self.now = now
    }
  }

  // What the sender hears while it sends: a message from the receiver, the end of the receiver's direction, or the
  // person cancelling.
  enum Heard {
    case message(FileMessage)
    case ended
    case cancelled
  }

  // Which of the transfer's tasks finished: the reader, the maker, the sender with how it ended, or the wait for the
  // receiver to end its direction once the transfer was over.
  private enum Finished {
    case read
    case made
    case sent(FileEnd)
    case lingered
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
    do {
      try await stream.send(.offer(offer))
      switch try await stream.next() {
      case .accept:
        break
      // No longer offered answers only a fetch.
      case .refuse(let refusal) where refusal != .gone:
        return .refused(refusal)
      case .failed(let failure):
        return .failed(failure)
      case nil:
        return .dropped
      default:
        return await fail(.badEntry, on: stream)
      }
    } catch {
      return .dropped
    }
    let parts = Parts(
      stream: stream,
      source: source,
      pace: pace,
      lingering: lingering,
      progress: progress,
      unreadable: unreadable
    )
    return await run(walk, from: nil, with: parts, cancelling: cancelling)
  }

  /// Takes up a transfer the link cut, on a stream that resumes it: once the receiver says where it stands, the walk
  /// goes on as ``send(_:as:on:source:pace:cancelling:lingering:progress:)`` sends one, after the bytes the receiver
  /// holds when they prove to be the file's own, else from the start of that item. The viewer sent `resume` first: the
  /// caller, when that is this Mac.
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
    let start: FileMaking.Start
    do {
      switch try await stream.next() {
      case .held(let held):
        guard walk.items.count == resume.offer.items, let place = FileMaking.Start(held, in: walk) else {
          return await fail(.badEntry, on: stream)
        }
        start = place
      case .landed(let landing) where resume.sharedMacReceives:
        return .landed(landing)
      case .refuse(let refusal) where resume.sharedMacReceives && resume.allows(refusal):
        return .refused(refusal)
      case .failed(let failure):
        return .failed(failure)
      case nil:
        return .dropped
      default:
        return await fail(.badEntry, on: stream)
      }
    } catch {
      return .dropped
    }
    let parts = Parts(
      stream: stream,
      source: source,
      pace: pace,
      lingering: lingering,
      progress: progress,
      unreadable: unreadable
    )
    return await run(walk, from: start, with: parts, cancelling: cancelling)
  }

  // What one transfer is sent with, whether it starts or is taken up.
  private struct Parts: Sendable {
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
    _ walk: FileWalk,
    from start: FileMaking.Start?,
    with parts: Parts,
    cancelling: (@escaping @Sendable () -> Void) -> Void
  ) async -> FileEnd {
    let (heard, hear) = AsyncStream<Heard>.makeStream()
    cancelling { hear.yield(.cancelled) }
    return await withTaskGroup(of: Finished.self) { group in
      // The one reader of the stream from here: credit, and the receiver's last word. Never cancelled while the
      // transfer runs, as a cancelled receive ends the stream: it ends as the receiver ends its direction, which it
      // does after its last word, or once it reads a failure.
      group.addTask {
        while let message = try? await parts.stream.next() {
          hear.yield(.message(message))
        }
        hear.yield(.ended)
        return .read
      }
      // The maker packs beside the sender at utility priority: under the picture's and the input's queues, never at
      // background, where LZMA packed at a fifth of its speed.
      let ahead = FileAhead()
      group.addTask(priority: .utility) {
        var maker = ahead.maker()
        var making = FileMaking(walk, source: parts.source, rate: parts.pace.rate, now: parts.pace.now, from: start)
        let tally = await making.make(into: &maker)
        Log.files.notice("Files packed: \(tally.line, privacy: .public)")
        return .made
      }
      group.addTask {
        var sender = Sender(
          stream: parts.stream,
          heard: heard.makeAsyncIterator(),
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
      return end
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
        if !read {
          group.addTask {
            await lingering()
            return .lingered
          }
        }
      case .lingered:
        group.cancelAll()
      case .made:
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
