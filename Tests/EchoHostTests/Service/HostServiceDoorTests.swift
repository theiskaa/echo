import EchoTestClock
import EchoTestSupport
import Synchronization
import Testing

@testable import EchoHost
@testable import EchoLink

struct HostServiceDoorTests {
  private static let allowed = KeyHash.sample("allowed")
  private static let opened = KeyHash.sample("opened")
  private static let stranger = KeyHash.sample("stranger")

  @Test(
    "the listener is told a Mac may skip the door only while it may connect here, read afresh for each connection",
    .timeLimit(.minutes(1))
  )
  func pairedFromList() async throws {
    let store = PairedMacsStore(keeping: .unsaved(), seal: TestSeal.make())
    try await store.remember(PairedMac(name: "Home", address: nil, key: Self.allowed, mayConnectHere: true))
    try await store.remember(PairedMac(name: "Studio", address: "studio.local", key: Self.opened, mayConnectHere: true))
    let told = Mutex<(@Sendable (KeyHash) async -> Bool)?>(nil)
    let service = Self.service(on: store) { paired, _, _ throws(LinkError) in
      told.withLock { $0 = paired }
      try? await ManualClock.never(.seconds(1))
      throw .closed
    }
    let running = Task { try await service.run() }
    await eventually { told.withLock { $0 != nil } }
    let paired = try #require(told.withLock { $0 })
    #expect(await paired(Self.allowed))
    #expect(await paired(Self.opened))
    #expect(await !paired(Self.stranger))
    // Forgotten, as a Mac this one doesn't open is once its leave is taken back, and no longer allowed here.
    try await store.stopAllowing(Self.allowed)
    try await store.stopAllowing(Self.opened)
    #expect(await store.mac(with: Self.allowed) == nil)
    #expect(await !paired(Self.allowed))
    #expect(await !paired(Self.opened))
    running.cancel()
    _ = await running.result
  }

  static func service(
    on store: PairedMacsStore,
    report: @escaping @Sendable (HostState) -> Void = { _ in },
    clock: some Clock<Duration> = ManualClock(),
    listen: @escaping HostService.Listen
  ) -> HostService {
    HostService(
      identity: Identity.sample("work"),
      name: "work",
      store: store,
      advert: nil,
      tailnet: nil,
      clock: clock,
      machine: HostService.Machine(
        capturing: { _ in FakeScreen().capturing },
        posting: { FakeHands().posting },
        landing: { .refusing },
        locks: { AsyncStream { $0.finish() } }
      ),
      listen: listen,
      report: report
    )
  }
}
