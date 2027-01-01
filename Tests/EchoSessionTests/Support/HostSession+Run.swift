import EchoLink
import EchoTestClock
import EchoWire
import Foundation

@testable import EchoHost

// Two copies, here and in the other test target of the shared Mac's session: a test target can't import another,
// and EchoTestSupport, which the iOS tests build too, can't import EchoHost.
extension HostSession {
  /// Runs a session as a test gives it: the picture stops as the session ends, a wait for a drag returns at once, and
  /// the viewer may hear this Mac. Unless said: no files land, nothing is kept of transfers from the session before,
  /// files are read from the disk, this Mac has no Tailscale, the wait at the side pace returns at once, the viewer is
  /// never too quiet, and no time passes on the clock each transfer is timed by.
  /// The default screen and input are still. Control is allowed, waits never expire, and notices are ignored.
  static func run(
    _ link: Link,
    capturing: Capturing = .still,
    posting: Posting = .still,
    sounding: Sounding = .none,
    mayControl: Bool = true,
    pause: @escaping @Sendable (Duration) async throws -> Void = ManualClock.never,
    ended: AsyncStream<Closing> = AsyncStream { _ in },
    told: @escaping @Sendable (Notice) async -> Void = { _ in },
    landing: Landing = .refusing,
    arrived: @escaping @Sendable (String, Int) async -> Void = { _, _ in },
    drops: HeldTransfers<HeldDrop>? = nil,
    fetches: HeldTransfers<Offered>? = nil,
    files: FileSource = .disk,
    paceWait: @escaping @Sendable (Duration) async throws -> Void = { _ in },
    quietWait: @escaping @Sendable (Duration) async throws -> Void = ManualClock.never,
    elapsed: @escaping @Sendable () -> Duration = { .zero },
    routes: (@Sendable () async -> [TailnetRoute]?)? = nil,
    tailnetMacs: (@Sendable () async -> [TailnetMac]?)? = nil
  ) async throws(LinkError) {
    let session = HostSession(
      link: link,
      capturing: capturing,
      posting: posting,
      sounding: sounding,
      waits: Waits(pause: pause, pace: paceWait, quiet: quietWait, elapsed: elapsed, drag: { _ in }),
      ties: Ties(
        ended: ended,
        after: nil,
        retire: { await $0.finish() },
        told: told,
        arrived: arrived,
        sent: { _, _ in },
        routes: routes,
        tailnetMacs: tailnetMacs,
        controlGrant: Grant(mayControl),
        soundGrant: SoundGrant(leave: true, paired: true)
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
