import EchoLink
import EchoTestSupport
import EchoWire
import Synchronization
import Testing

@testable import EchoHost

extension HostServiceTests {
  private static func macs(_ names: [String]) throws -> [TailnetMac] {
    try names.enumerated()
      .map { place, name in
        let route = try #require(TailnetRoute(.ipv4, bytes: [100, 64, 0, UInt8(place + 2)]))
        return try #require(TailnetMac(name: name, route: route))
      }
  }

  private static func route() throws -> TailnetRoute {
    try #require(TailnetRoute(.ipv4, bytes: [100, 64, 0, 1]))
  }

  // Reads the viewer's control lane until `wanted` comes.
  private static func read(_ viewer: Link, until wanted: (ControlMessage) -> Bool) async throws -> ControlMessage {
    while true {
      let message = try await viewer.control.receive()
      if wanted(message) {
        return message
      }
    }
  }

  @Test("the tailnet's Macs are told only while the session runs: none once its viewer is stopped")
  func revoked() async throws {
    let macs = try Self.macs(["studio"])
    let answer = TailnetAnswer(routes: [try Self.route()], macs: macs)
    let (service, store, _, _) = try make(tailnet: Tailnet(macs: { [] }, answer: { answer }))
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    _ = try await Self.enter(viewer)
    await eventually { await service.current != nil }
    let number = try #require(await service.current?.number)
    #expect(await service.tailnetMacs(for: number, key: viewerKey, paired: true, since: .zero) == macs)
    await service.stopSession()
    #expect(await service.tailnetMacs(for: number, key: viewerKey, paired: true, since: .zero) == nil)
    close()
    await served
  }

  @Test("a viewer no longer allowed in the paired list hears none, even before its session is told to end")
  func notAllowed() async throws {
    let macs = try Self.macs(["studio"])
    let answer = TailnetAnswer(routes: [try Self.route()], macs: macs)
    let (service, store, _, _) = try make(tailnet: Tailnet(macs: { [] }, answer: { answer }))
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    _ = try await Self.enter(viewer)
    await eventually { await service.current != nil }
    let number = try #require(await service.current?.number)
    try await store.stopAllowing(viewerKey)
    #expect(await service.tailnetMacs(for: number, key: viewerKey, paired: true, since: .zero) == nil)
    #expect(await service.tailnetMacs(for: number, key: viewerKey, paired: false, since: .zero) == macs)
    close()
    await served
  }

  @Test("an answer that comes after the viewer was forgotten is told to nobody")
  func delayedAnswer() async throws {
    let macs = try Self.macs(["studio"])
    let (gate, open) = AsyncStream<Void>.makeStream()
    let answer = TailnetAnswer(routes: [try Self.route()], macs: macs)
    let asked = Mutex(0)
    let tailnet = Tailnet(
      macs: { [] },
      answer: {
        asked.withLock { $0 += 1 }
        for await _ in gate {
          break
        }
        return answer
      }
    )
    let (service, store, _, _) = try make(tailnet: tailnet)
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    _ = try await Self.enter(viewer)
    await eventually { await service.current != nil }
    let number = try #require(await service.current?.number)
    async let told = service.tailnetMacs(for: number, key: viewerKey, paired: true, since: .zero)
    await eventually { asked.withLock { $0 } > 0 }
    try await service.stopAllowing(viewerKey)
    open.yield()
    open.finish()
    #expect(await told == nil)
    close()
    await served
  }

  @Test("the Macs come from an ask made after the viewer was let in, so a Tailscale account left since is never told")
  func accountChanged() async throws {
    let first = try Self.macs(["old"])
    let second = try Self.macs(["new"])
    let listed = Mutex(first)
    let asked = Mutex(0)
    let route = try Self.route()
    let tailnet = Tailnet(
      macs: { [] },
      answer: {
        asked.withLock { $0 += 1 }
        return TailnetAnswer(routes: [route], macs: listed.withLock { $0 })
      }
    )
    let (service, store, clock, _) = try make(tailnet: tailnet)
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    let earlier = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let servedEarlier: Void = service.serve(earlier.host)
    _ = try await Self.enter(earlier.viewer)
    _ = try await Self.read(earlier.viewer) { $0 == .routes(Routes(firstOf: [route])) }
    await service.endSession()
    clock.advance(by: .seconds(1))
    earlier.close()
    await servedEarlier
    listed.withLock { $0 = second }
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    _ = try await Self.enter(viewer)
    try await viewer.control.send(.tailnetWanted(TailnetWanted()))
    let told = try await Self.read(viewer) { message in
      if case .tailnetMacs = message {
        return true
      }
      return false
    }
    #expect(told == .tailnetMacs(TailnetMacs(firstOf: second)))
    #expect(asked.withLock { $0 } == 2)
    close()
    await served
  }

  @Test("a Mac paired just now and forgotten before its session starts is turned away and hears nothing of the tailnet")
  func forgottenAsPaired() async throws {
    let (gate, open) = AsyncStream<Void>.makeStream()
    let hands = FakeHands()
    let asked = Mutex(0)
    let tailnet = Tailnet(
      macs: { [] },
      answer: {
        asked.withLock { $0 += 1 }
        return TailnetAnswer(routes: [])
      }
    )
    let store = PairedMacsStore(keeping: .unsaved(), seal: TestSeal.make())
    let states = Recorder<HostState>()
    let service = HostService(
      identity: Identity.sample("work"),
      name: "work",
      store: store,
      advert: nil,
      tailnet: tailnet,
      clock: ManualClock(),
      machine: HostService.Machine(
        capturing: { _ in FakeScreen().capturing },
        posting: {
          for await _ in gate {
            break
          }
          return hands.posting
        },
        landing: { .refusing },
        locks: { AsyncStream { $0.finish() } }
      ),
      report: { states.record($0) }
    )
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    async let entered = Self.enter(viewer, knowsMac: false)
    await service.decide(true, id: try await waitForRequest(states), control: false, remember: true)
    _ = try await entered
    try await service.stopAllowing(viewerKey)
    open.yield()
    open.finish()
    #expect(try await viewer.control.receive() == .notice(.ended))
    close()
    await served
    #expect(asked.withLock { $0 } == 0)
    #expect(states.all.allSatisfy { $0.viewer == nil })
  }
}
