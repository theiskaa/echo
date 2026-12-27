import EchoWire
import Foundation

/// The receiver's side of one transfer it accepted: each entry checked by ``FileIntake`` before it is made, a file's
/// data written as it comes, a packed block collected by ``FileUnpacking`` and its entries and data then taken as if
/// they had come in its place, credit given back for the bytes on the wire as they are taken, links made last, after
/// every file, and each folder left as it came once everything in it is. A failure throws everything away, with the
/// block it was collecting; a stream that ends before done leaves what was written, for the caller to keep or throw
/// away, and a later stream takes it up with ``resume(_:on:until:cancelling:lingering:progress:elapsed:)``.
public enum FileReceiving {
  // What the receiver hears: the message it asked the stream for, the person cancelling, or the wait for a sender to
  // answer a cancel running out.
  enum Heard {
    case read(Result<FileMessage?, LinkError>)
    case cancelled
    case overdue
  }

  /// Receives a transfer, after its accept was sent.
  ///
  /// The person cancels through the call `cancelling` is handed: the sender is told at once, even while it sends
  /// nothing, and everything is thrown away. A read then still waiting on the sender is left to come back, as the
  /// sender ends its direction once told, until `lingering` returns: cutting it short would end the stream under the
  /// failure just sent. Never by cancelling the task, which would end the stream before the other Mac is told;
  /// cancelling the task, as the session ending does, cuts the transfer.
  ///
  /// - Parameters:
  ///   - offer: What was offered.
  ///   - stream: The transfer's stream; the caller answers and ends it after.
  ///   - store: Where it is written.
  ///   - cancelling: Handed the call that cancels this transfer; a cancel once it has ended changes nothing.
  ///   - lingering: Waits as long as a sender is given to end its direction once the person cancelled.
  ///   - progress: Told the bytes of files taken so far.
  ///   - elapsed: Time on the clock the transfer is timed by, read whenever asked; the system's unless said.
  /// - Returns: How it ended; on a failure here, the sender was told.
  public static func receive(
    _ offer: FileOffer,
    on stream: SideStream<FileMessage>,
    into store: FileStore,
    cancelling: (@escaping @Sendable () -> Void) -> Void = { _ in },
    lingering: @escaping @Sendable () async -> Void = {},
    progress: @escaping @Sendable (UInt64) -> Void = { _ in },
    elapsed: @escaping @Sendable () -> Duration = ContinuousClock.continuous.elapsed()
  ) async -> FileArrival {
    let hearing = AsyncStream<Heard>.makeStream()
    cancelling { hearing.continuation.yield(.cancelled) }
    return await run(
      PartialArrival(offer, store: store),
      resumed: nil,
      on: stream,
      hearing: hearing,
      lingering: lingering,
      progress: progress,
      elapsed: elapsed
    )
  }

  /// Takes up a transfer the link cut, on a stream that resumes it: says where it stands, with the SHA-256 of what it
  /// wrote of the file it was in, read back, then goes on as
  /// ``receive(_:on:into:cancelling:lingering:progress:elapsed:)`` does, from where the sender says. `resume` was
  /// sent first, by the viewer: the caller, when it is this Mac. The reading back stops as the sender fails, as one
  /// that cancelled does, refuses, or is gone, or as the person cancels, each then taken as it would be after; or as
  /// `another` returns, when what is held is kept as it was, and the stream ends with nothing said.
  ///
  /// - Parameters:
  ///   - partial: What was kept of it.
  ///   - stream: The stream that resumes it; the caller answers and ends it after.
  ///   - another: Returns once another transfer waits for this one, or none can come; nil when none ever does.
  ///   - cancelling: Handed the call that cancels this transfer; a cancel once it has ended changes nothing.
  ///   - lingering: Waits as long as a sender is given to end its direction once the person cancelled.
  ///   - progress: Told the bytes of files taken so far, those kept included.
  ///   - elapsed: Time on the clock the transfer is timed by, read whenever asked; the system's unless said.
  /// - Returns: How it ended: refused too when the sender no longer has it.
  public static func resume(
    _ partial: PartialArrival,
    on stream: SideStream<FileMessage>,
    until another: (@Sendable () async -> Void)? = nil,
    cancelling: (@escaping @Sendable () -> Void) -> Void = { _ in },
    lingering: @escaping @Sendable () async -> Void = {},
    progress: @escaping @Sendable (UInt64) -> Void = { _ in },
    elapsed: @escaping @Sendable () -> Duration = ContinuousClock.continuous.elapsed()
  ) async -> FileArrival {
    // A drag is never held, so none comes back; without its resume it would run as one from its start.
    guard let resumed = FileResume(offer: partial.offer) else {
      partial.store.discard()
      return .failed(.badEntry)
    }
    var partial = partial
    let (stopped, stop) = AsyncStream<Void>.makeStream()
    let hearing = AsyncStream<Heard>.makeStream()
    cancelling {
      stop.yield()
      hearing.continuation.yield(.cancelled)
    }
    // Unstructured: the stream's first read, under way while what is held is read back and then handed to the
    // transfer's one reader, as a read cut short would end the stream.
    let first = Task { () -> Result<FileMessage?, LinkError> in
      defer { stop.finish() }
      let read: Result<FileMessage?, LinkError>
      do throws(LinkError) {
        read = .success(try await stream.next())
      } catch {
        read = .failure(error)
      }
      // The sender failed, as one that cancelled does, refused, or is gone: nothing read back would be heard.
      switch read {
      case .success(.failed?), .success(.refuse?), .success(nil), .failure:
        stop.yield()
      case .success:
        break
      }
      return read
    }
    switch await readBack(partial, stopped: stopped, another: another) {
    case .held(let held, let readBack):
      partial = readBack
      do {
        try await stream.send(.held(held))
      } catch {
        first.cancel()
        return .cut(partial)
      }
    case .stopped:
      break
    case .gaveWay, nil:
      first.cancel()
      return .cut(partial)
    }
    return await run(
      partial,
      resumed: resumed,
      first: first,
      on: stream,
      hearing: hearing,
      lingering: lingering,
      progress: progress,
      elapsed: elapsed
    )
  }

  // Runs a transfer: `hearing` is what the receiver hears, a person's cancel already told to it.
  private static func run(
    _ partial: PartialArrival,
    resumed: FileResume?,
    first: Task<Result<FileMessage?, LinkError>, Never>? = nil,
    on stream: SideStream<FileMessage>,
    hearing: (stream: AsyncStream<Heard>, continuation: AsyncStream<Heard>.Continuation),
    lingering: @escaping @Sendable () async -> Void,
    progress: @escaping @Sendable (UInt64) -> Void,
    elapsed: @escaping @Sendable () -> Duration
  ) async -> FileArrival {
    let (asks, ask) = AsyncStream<Void>.makeStream()
    let (heard, hear) = hearing
    let (ending, kept) = await withTaskGroup(of: Void.self) { group in
      // The one reader of the stream: a message each time the receiver asks, so at most one waits unread here, and a
      // read is under way only while the receiver waits for it. So ending the reader once the receiver has decided
      // cuts short no read, but one a cancel overtook that didn't come back in time. A taken up transfer's first read,
      // begun as it read back what it held, is the first it hands on.
      group.addTask {
        var first = first
        for await _ in asks {
          if let read = first {
            first = nil
            let value = await withTaskCancellationHandler {
              await read.value
            } onCancel: {
              read.cancel()
            }
            hear.yield(.read(value))
            continue
          }
          do throws(LinkError) {
            hear.yield(.read(.success(try await stream.next())))
          } catch {
            hear.yield(.read(.failure(error)))
          }
        }
      }
      var receiver = Receiver(
        partial,
        resumed: resumed,
        stream: stream,
        ask: ask,
        heard: heard.makeAsyncIterator(),
        progress: progress,
        elapsed: elapsed
      )
      let ending = await receiver.run()
      Log.files.notice("Files timed, receiving \(receiver.times.receiving, privacy: .public)")
      ask.finish()
      if receiver.asking {
        group.addTask {
          await lingering()
          hear.yield(.overdue)
        }
        await receiver.answered()
      }
      hear.finish()
      group.cancelAll()
      return (ending, receiver.kept)
    }
    if !ending.keeps {
      partial.store.discard()
    }
    return ending.arrival(kept)
  }
}
