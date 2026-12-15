import EchoLink
import EchoTestClock
import EchoWire
import Foundation

@testable import EchoHost

// Two copies, here and in the other test target of the shared Mac's session: a test target can't import another,
// and EchoTestSupport, which the iOS tests build too, can't import EchoHost.
extension HostSession {
  /// Runs a session as a test gives it. Unless said: no files land, nothing is kept of transfers from the session
  /// before, files are read from the disk, the picture stops as the session ends, this Mac has no Tailscale, and the
  /// waits at the side pace and for a drag return at once, the viewer is never too quiet, and a fetch is timed on
  /// the system's clock.
  static func run(
    _ link: Link,
    capturing: Capturing,
    posting: Posting,
    sounding: Sounding = .none,
    soundGrant: SoundGrant = SoundGrant(leave: true),
    mayControl: Bool,
    pause: @escaping @Sendable (Duration) async throws -> Void,
    ended: AsyncStream<Closing>,
    told: @escaping @Sendable (Notice) async -> Void,
    landing: Landing = .refusing,
    arrived: @escaping @Sendable (String, Int) async -> Void = { _, _ in },
    sent: @escaping @Sendable (String, Int) async -> Void = { _, _ in },
    drops: HeldTransfers<HeldDrop>? = nil,
    fetches: HeldTransfers<Offered>? = nil,
    files: FileSource = .disk,
    paceWait: @escaping @Sendable (Duration) async throws -> Void = { _ in },
    quietWait: @escaping @Sendable (Duration) async throws -> Void = ManualClock.never,
    elapsed: @escaping @Sendable () -> Duration = ContinuousClock.continuous.elapsed(),
    dragWait: @escaping @Sendable (Duration) async throws -> Void = { _ in },
    retire: @escaping @Sendable (Capturing) async -> Void = { await $0.finish() },
    after: (@Sendable () async -> Void)? = nil,
    routes: (@Sendable () async -> [TailnetRoute]?)? = nil,
    tailnetMacs: (@Sendable () async -> [TailnetMac]?)? = nil
  ) async throws(LinkError) {
    let session = HostSession(
      link: link,
      capturing: capturing,
      posting: posting,
      sounding: sounding,
      mayControl: mayControl,
      waits: Waits(pause: pause, pace: paceWait, quiet: quietWait, elapsed: elapsed, drag: dragWait),
      ties: Ties(
        ended: ended,
        after: after,
        retire: retire,
        told: told,
        arrived: arrived,
        sent: sent,
        routes: routes,
        tailnetMacs: tailnetMacs,
        soundGrant: soundGrant
      ),
      files: Files(
        landing: landing,
        drops: drops ?? HeldTransfers(pause: pause, discard: { $0.discard() }),
        fetches: fetches ?? HeldTransfers(pause: pause),
        source: files
      )
    )
    try await session.run()
  }
}
