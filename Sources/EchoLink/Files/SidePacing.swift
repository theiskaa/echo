import Foundation
import Synchronization

/// The side pace one Mac keeps between its transfers, set by its own clock probes, and the log lines of each transfer
/// sent at it: how fast it went, and the pace a second at a time. A class, as its `Mutex` can't be copied, and not an
/// actor, as a clock reply sets the pace and each piece of a transfer asks it without a wait.
public final class SidePacing: Sendable {
  private struct State {
    var pace = SidePace()
    var run: Run?
  }

  // The transfer under way: when it began on its own clock, the pace's cuts before it, the bytes it put on the wire,
  // and its trace, which goes by the probes' host time.
  private struct Run {
    let began: Duration
    let cuts: Int
    var wire: UInt64 = 0
    var trace: PaceTrace
  }

  private let state = Mutex(State())

  /// A pace at its first rate, nothing sent yet.
  public init() {}

  /// Whether a transfer is being sent at the pace now: from ``begin(pause:cancelled:elapsed:quiet:)`` until
  /// ``ended(_:handed:of:over:)``.
  public var isSending: Bool {
    state.withLock { $0.run != nil }
  }

  /// A clock probe came back, which sets the pace.
  ///
  /// - Parameters:
  ///   - roundTrip: Its round trip, without the time the other Mac held it.
  ///   - at: When it came back, in host time.
  public func heard(_ roundTrip: Duration, at: UInt64) {
    let nanoseconds = roundTrip / .nanoseconds(1)
    state.withLock { state in
      state.pace.heard(UInt64(max(0, nanoseconds)), at: at)
      if let wire = state.run?.wire {
        state.run?.trace.note(state.pace, wire: wire, at: at)
      }
    }
  }

  /// Begins a transfer at the pace, one at a time: its log lines start now and end at ``ended(_:handed:of:over:)``.
  ///
  /// - Parameters:
  ///   - pause: Waits between pieces; the clock's sleep outside tests.
  ///   - cancelled: Whether the person cancelled the transfer, which ends a wait.
  ///   - elapsed: Time on the clock `pause` sleeps on, read whenever asked: the transfer is timed from now on it.
  ///   - quiet: Waits out how long the receiver may say nothing, apart from the waits at the pace.
  /// - Returns: The pace the transfer is sent at.
  public func begin(
    pause: @escaping @Sendable (Duration) async throws -> Void,
    cancelled: @escaping @Sendable () -> Bool,
    elapsed: @escaping @Sendable () -> Duration,
    quiet: @escaping @Sendable (Duration) async throws -> Void
  ) -> FileSending.Pace {
    let began = elapsed()
    state.withLock { state in
      state.run = Run(began: began, cuts: state.pace.cuts, trace: PaceTrace(cuts: state.pace.cuts))
    }
    return FileSending.Pace(
      piece: { self.state.withLock { $0.pace.piece } },
      sent: { bytes in
        self.state.withLock { state in
          state.pace.sent(bytes)
          state.run?.wire += UInt64(bytes)
          return state.pace.gap(after: bytes)
        }
      },
      wait: { nanoseconds in
        guard !cancelled() else {
          throw CancellationError()
        }
        try await pause(.nanoseconds(Int64(clamping: nanoseconds)))
        guard !cancelled() else {
          throw CancellationError()
        }
      },
      unread: { self.state.withLock { $0.pace.unread } },
      cancelled: cancelled,
      rate: { self.state.withLock { $0.pace.bytesPerSecond } },
      now: { elapsed() - began },
      quiet: quiet
    )
  }

  /// The transfer sent at the pace ended: its log lines, by the bytes it handed to the link until its sending was over
  /// and the bytes on the wire that carried them, packed or not, how it ended, and where the pace ended with the cuts
  /// it made meanwhile, so a slow one can be told from the link's own speed and a cancelled one isn't counted whole:
  /// sizes and rates only, never a name.
  ///
  /// - Parameters:
  ///   - end: How it ended.
  ///   - handed: The bytes of files it handed to the link.
  ///   - total: The bytes of files offered.
  ///   - over: When its sending was over, before the other Mac was given time to end its side, as the `elapsed` the
  ///     transfer began with read it.
  public func ended(_ end: FileEnd, handed: UInt64, of total: UInt64, over: Duration) {
    let (run, rate, cuts) = state.withLock { state in
      defer { state.run = nil }
      return (state.run, state.pace.bytesPerSecond, state.pace.cuts)
    }
    guard let run else {
      return
    }
    let taken = over - run.began
    let milliseconds = max(1, taken.components.seconds * 1000 + taken.components.attoseconds / 1_000_000_000_000_000)
    let megabytes = Double(run.wire) / 1_000_000
    let outcome =
      switch end {
      case .landed: "sent"
      case .failed(.cancelled): "cancelled"
      case .cut: "cut"
      case .unanswered: "unanswered"
      case .refused, .failed, .dropped, .notOpened, .displayChanged, .notKept, .notControlled: "failed"
      }
    Log.files.notice(
      """
      Files \(outcome, privacy: .public): \(handed, privacy: .public) of \(total, privacy: .public) bytes in \
      \(milliseconds, privacy: .public) ms, \(Int64(clamping: handed) / milliseconds, privacy: .public) KB/s; \
      \(megabytes, format: .fixed(precision: 1), privacy: .public) MB on the wire; \
      pace now \(rate / 1000, privacy: .public) KB/s, \(cuts - run.cuts, privacy: .public) cuts
      """
    )
    for line in run.trace.lines {
      Log.files.notice("Files paced, rate/sent KB/s, queue/target+base ms, cuts, from second \(line, privacy: .public)")
    }
  }
}
