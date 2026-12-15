import EchoWire
import Foundation

/// The receiver's side of one transfer it accepted: each entry checked by ``FileIntake`` before it is made, a file's
/// data written as it comes, a packed block collected by ``FileUnpacking`` and its entries and data then taken as if
/// they had come in its place, credit given back for the bytes on the wire as they are taken, links made last, after
/// every file, and each folder left as it came once everything in it is. A failure throws everything away, with the
/// block it was collecting; a stream that ends before done leaves what was written, for the caller to keep or throw
/// away, and a later stream takes it up with ``resume(_:on:cancelling:lingering:progress:elapsed:)``.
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
    await run(
      PartialArrival(offer, store: store),
      resumed: nil,
      on: stream,
      cancelling: cancelling,
      lingering: lingering,
      progress: progress,
      elapsed: elapsed
    )
  }

  /// Takes up a transfer the link cut, on a stream that resumes it: says where it stands, with the SHA-256 of what it
  /// wrote of the file it was in, read back, then goes on as
  /// ``receive(_:on:into:cancelling:lingering:progress:elapsed:)`` does, from where the sender says. `resume` was
  /// sent first, by the viewer: the caller, when it is this Mac.
  ///
  /// - Parameters:
  ///   - partial: What was kept of it.
  ///   - stream: The stream that resumes it; the caller answers and ends it after.
  ///   - cancelling: Handed the call that cancels this transfer; a cancel once it has ended changes nothing.
  ///   - lingering: Waits as long as a sender is given to end its direction once the person cancelled.
  ///   - progress: Told the bytes of files taken so far, those kept included.
  ///   - elapsed: Time on the clock the transfer is timed by, read whenever asked; the system's unless said.
  /// - Returns: How it ended: refused too when the sender no longer has it.
  public static func resume(
    _ partial: PartialArrival,
    on stream: SideStream<FileMessage>,
    cancelling: (@escaping @Sendable () -> Void) -> Void = { _ in },
    lingering: @escaping @Sendable () async -> Void = {},
    progress: @escaping @Sendable (UInt64) -> Void = { _ in },
    elapsed: @escaping @Sendable () -> Duration = ContinuousClock.continuous.elapsed()
  ) async -> FileArrival {
    var partial = partial
    let held = partial.readBack()
    do {
      try await stream.send(.held(held))
    } catch {
      return .cut(partial)
    }
    return await run(
      partial,
      resumed: FileResume(offer: partial.offer),
      on: stream,
      cancelling: cancelling,
      lingering: lingering,
      progress: progress,
      elapsed: elapsed
    )
  }

  private static func run(
    _ partial: PartialArrival,
    resumed: FileResume?,
    on stream: SideStream<FileMessage>,
    cancelling: (@escaping @Sendable () -> Void) -> Void,
    lingering: @escaping @Sendable () async -> Void,
    progress: @escaping @Sendable (UInt64) -> Void,
    elapsed: @escaping @Sendable () -> Duration
  ) async -> FileArrival {
    let (asks, ask) = AsyncStream<Void>.makeStream()
    let (heard, hear) = AsyncStream<Heard>.makeStream()
    cancelling { hear.yield(.cancelled) }
    let (ending, kept) = await withTaskGroup(of: Void.self) { group in
      // The one reader of the stream: a message each time the receiver asks, so at most one waits unread here, and a
      // read is under way only while the receiver waits for it. So ending the reader once the receiver has decided
      // cuts short no read, but one a cancel overtook that didn't come back in time.
      group.addTask {
        for await _ in asks {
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
