import EchoLink
import EchoTestClock
import EchoWire
import Foundation

@testable import EchoHost

// Two copies, here and in the other test target of the shared Mac's session: a test target can't import another,
// and EchoTestSupport, which the iOS tests build too, can't import EchoHost.
extension HostSession {
  /// Runs a session as a test gives it. Unless said: no files land, nothing is kept of transfers from the session
  /// before, files are read from the disk, the picture stops as the session ends, this Mac has no routes, and the
  /// waits at the side pace and for a drag return at once, the viewer is never too quiet, and no time passes on
  /// the clock each transfer is timed by, and the viewer is a Mac.
  /// By default the viewer can control a fake screen. No wait expires and no end or notice is supplied.
  static func run(
    _ link: Link,
    capturing: Capturing = FakeScreen().capturing,
    posting: Posting,
    sounding: Sounding = .none,
    soundGrant: SoundGrant = SoundGrant(leave: true),
    unlockGrant: Grant = Grant(false),
    controlGrant: Grant = Grant(true),
    pause: @escaping @Sendable (Duration) async throws -> Void = ManualClock.never,
    ended: AsyncStream<Closing> = AsyncStream { _ in },
    told: @escaping @Sendable (Notice) async -> Void = { _ in },
    landing: Landing = .refusing,
    arrived: @escaping @Sendable (String, Int) async -> Void = { _, _ in },
    sent: @escaping @Sendable (String, Int) async -> Void = { _, _ in },
    drops: HeldTransfers<HeldDrop>? = nil,
    fetches: HeldTransfers<Offered>? = nil,
    files: FileSource = .disk,
    paceWait: @escaping @Sendable (Duration) async throws -> Void = { _ in },
    quietWait: @escaping @Sendable (Duration) async throws -> Void = ManualClock.never,
    elapsed: @escaping @Sendable () -> Duration = { .zero },
    dragWait: @escaping @Sendable (Duration) async throws -> Void = { _ in },
    retire: @escaping @Sendable (Capturing) async -> Void = { await $0.finish() },
    after: (@Sendable () async -> Void)? = nil,
    device: ViewerKind = .mac
  ) async throws(LinkError) {
    var session = HostSession(
      link: link,
      capturing: capturing,
      posting: posting,
      sounding: sounding,
      waits: Waits(pause: pause, pace: paceWait, quiet: quietWait, elapsed: elapsed, drag: dragWait),
      ties: Ties(
        ended: ended,
        after: after,
        retire: retire,
        told: told,
        arrived: arrived,
        sent: sent,
        routes: nil,
        tailnetMacs: nil,
        controlGrant: controlGrant,
        soundGrant: soundGrant,
        unlockGrant: unlockGrant
      ),
      files: Files(
        landing: landing,
        drops: drops ?? HeldTransfers(pause: pause, discard: { $0.discard() }),
        fetches: fetches ?? HeldTransfers(pause: pause),
        source: files
      )
    )
    session.device = device
    try await session.run()
  }
}
