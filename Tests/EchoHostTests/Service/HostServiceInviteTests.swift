import CryptoKit
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost
@testable import EchoLink

struct HostServiceInviteTests {
  private let phone = KeyHash.sample("iPhone")
  private let tablet = KeyHash.sample("iPad")

  @Test("an invite names this Mac, its key, its local host and its address in the tailnet, with a secret of its own")
  func carries() async throws {
    let name = try #require(TailnetRoute(.name, bytes: Array("work.example.ts.net".utf8)))
    let address = try #require(TailnetRoute(.ipv4, bytes: [100, 64, 0, 1]))
    let made = try make(
      advert: Advert(name: "work", host: "work.local"),
      tailnet: Tailnet(macs: { [] }, answer: { TailnetAnswer(routes: [name, address]) })
    )
    let first = try #require(await made.service.newInvite())
    let second = try #require(await made.service.newInvite())
    #expect(first.keyHash == made.identity.keyHash)
    #expect(first.name == "work")
    #expect(first.host == "work.local")
    #expect(first.route == address)
    #expect(first.secret != second.secret)
  }

  @Test("a Mac with no local host name and no answer from Tailscale makes no invite: a code would say nowhere to dial")
  func nowhere() async throws {
    let service = try make(advert: nil).service
    #expect(await service.newInvite() == nil)
    let route = try #require(TailnetRoute(.ipv4, bytes: [100, 64, 0, 1]))
    let tailnet = Tailnet(macs: { [] }, answer: { TailnetAnswer(routes: [route]) })
    let onTailnet = try make(advert: nil, tailnet: tailnet).service
    #expect(await onTailnet.newInvite()?.route == route)
  }

  @Test("a scan's request has no code; allowed, the device is let in and remembered as the person chose")
  func allowed() async throws {
    let (service, store, _, states, _) = try make()
    let invite = try #require(await service.newInvite())
    let (viewer, host, close) = Link.memoryPair(viewer: phone, host: invite.keyHash)
    async let served: Void = service.serve(host)
    async let entered = Self.enter(viewer, with: invite)
    let request = try await waitForRequest(states)
    #expect(request.code == nil)
    #expect(request.name == "iPhone")
    await service.decide(true, id: request.id, control: true, remember: true)
    #expect(try await entered == "work")
    let saved = await store.mac(with: phone)
    #expect(saved?.mayConnectHere == true)
    #expect(saved?.mayControl == true)
    close()
    await served
  }

  @Test("a scan welcomed just before sharing closed for an update is let go without a word, never told it ran out")
  func scanAfterClosing() async throws {
    let (service, _, _, states, _) = try make()
    let invite = try #require(await service.newInvite())
    let (viewer, host, close) = Link.memoryPair(viewer: phone, host: invite.keyHash)
    async let served: Void = service.serve(host)
    try await viewer.control.send(.hello(Hello(name: "iPhone", device: .iPhone)))
    guard case .welcome(let welcome) = try await viewer.control.receive(), !welcome.paired else {
      Issue.record("The device wasn't welcomed as a new one")
      return
    }
    #expect(await service.closeIfIdle() == .closed)
    let proof = InviteProof.make(with: SymmetricKey(data: invite.secret), mac: viewer.peer, viewer: viewer.local)
    try await viewer.control.send(.pairInvite(PairInvite(proof: proof)))
    await #expect(throws: LinkError.closed) {
      try await viewer.control.receive()
    }
    close()
    await served
    #expect(states.all.allSatisfy { $0.request == nil })
  }

  @Test("spending a good proof ends every invite: the used one reads as used, another as ran out, while Allow waits")
  func spendEndsAll() async throws {
    let (service, _, _, states, _) = try make()
    let older = try #require(await service.newInvite())
    let newer = try #require(await service.newInvite())
    let first = Link.memoryPair(viewer: phone, host: newer.keyHash)
    async let servedFirst: Void = service.serve(first.host)
    async let enteredFirst = try? Self.enter(first.viewer, with: newer)
    let request = try await waitForRequest(states)
    for (invite, used) in [(newer, true), (older, false)] {
      let (viewer, host, close) = Link.memoryPair(viewer: tablet, host: invite.keyHash)
      async let served: Void = service.serve(host)
      await #expect(throws: LinkError.inviteSpent("work", used: used)) {
        try await Self.enter(viewer, as: "iPad", with: invite)
      }
      close()
      await served
    }
    #expect(states.last?.request == request)
    await service.decide(false, id: request.id, control: false, remember: false)
    _ = await enteredFirst
    first.close()
    await servedFirst
  }

  @Test("an invite is good for a minute from when it shows, then reads as ran out")
  func aMinute() async throws {
    let (service, _, clock, _, _) = try make()
    let invite = try #require(await service.newInvite())
    clock.advance(by: .seconds(60))
    await expectRanOut(invite, on: service)
  }

  @Test("closing the code ends every invite, and a device that scanned one and waits for Allow is told no")
  func closing() async throws {
    let (service, _, _, states, _) = try make()
    let invite = try #require(await service.newInvite())
    let spare = try #require(await service.newInvite())
    let (viewer, host, close) = Link.memoryPair(viewer: phone, host: invite.keyHash)
    async let served: Void = service.serve(host)
    async let entered = Result { () async throws(LinkError) in try await Self.enter(viewer, with: invite) }
    _ = try await waitForRequest(states)
    await service.endInvites()
    let outcome = await entered
    #expect(throws: LinkError.declined("work")) { try outcome.get() }
    #expect(states.last?.request == nil)
    close()
    await served
    await expectRanOut(spare, on: service)
  }

  @Test("closing the code leaves a request with a code to compare waiting: it is the card's")
  func closingKeepsTheCard() async throws {
    let (service, _, _, states, _) = try make()
    _ = try #require(await service.newInvite())
    let (viewer, host, close) = Link.memoryPair(viewer: phone, host: KeyHash.sample("host"))
    async let served: Void = service.serve(host)
    async let entered = try? Self.enter(viewer, with: nil)
    let request = try await waitForRequest(states)
    await service.endInvites()
    #expect(states.last?.request == request)
    await service.decide(false, id: request.id, control: false, remember: false)
    _ = await entered
    close()
    await served
  }

  @Test("a scan whose code stopped showing after its proof was used is told no at once, and asks nobody")
  func endedBeforeAsking() async throws {
    let (service, _, _, states, _) = try make()
    let invite = try #require(await service.newInvite())
    let (viewer, host, close) = Link.memoryPair(viewer: phone, host: invite.keyHash)
    let approval = await service.approval(for: host, 1)
    async let entered = try? Self.enter(viewer, with: invite)
    try #require(await host.saysHello())
    try await host.control.send(.welcome(Welcome(name: "work", paired: false)))
    guard case .pairInvite(let sent) = try await host.control.receive() else {
      Issue.record("no proof came")
      return
    }
    #expect(await approval.check(sent.proof) == nil)
    #expect(await approval.begin())
    #expect(await approval.spend(sent.proof) == nil)
    await service.endInvites()
    // Unstructured: the ask under test, cancelled below so it never outlives the test.
    let asking = Task { await approval.ask(PairingRequest(scanned: "iPhone", device: .mac)) }
    await settle()
    #expect(states.all.allSatisfy { $0.request == nil })
    asking.cancel()
    #expect(await asking.value == false)
    close()
    _ = await entered
  }

  @Test("locking the screen ends every invite, and a device waiting for Allow is told no")
  func locking() async throws {
    let (locks, lock) = AsyncStream<ScreenLock>.makeStream()
    let (service, _, _, states, _) = try make(locks: locks)
    lock.yield(.unlocked)
    let invite = try #require(await service.newInvite())
    let spare = try #require(await service.newInvite())
    let (viewer, host, close) = Link.memoryPair(viewer: phone, host: invite.keyHash)
    async let served: Void = service.serve(host)
    async let entered = Result { () async throws(LinkError) in try await Self.enter(viewer, with: invite) }
    _ = try await waitForRequest(states)
    lock.yield(.locked)
    let outcome = await entered
    #expect(throws: LinkError.declined("work")) { try outcome.get() }
    close()
    await served
    await expectRanOut(spare, on: service)
  }

  @Test("turning sharing off ends every invite, and no new one is made")
  func sharingOff() async throws {
    let (service, _, _, _, _) = try make()
    let invite = try #require(await service.newInvite())
    await service.stop()
    #expect(await service.newInvite() == nil)
    await expectRanOut(invite, on: service)
  }

  @Test("a proof that matches no invite counts as one of the minute's three tries, and a good one then stays good")
  func tries() async throws {
    let (service, _, clock, states, identity) = try make()
    let never = Invite.sample(for: identity.keyHash, secret: 9)
    for _ in 0..<3 {
      await expectRanOut(never, on: service)
    }
    // The tries spent, no proof is looked at: the next is told no as a code would be, whatever it holds.
    let fourth = Link.memoryPair(viewer: tablet, host: never.keyHash)
    async let servedFourth: Void = service.serve(fourth.host)
    await #expect(throws: LinkError.declined("work")) {
      try await Self.enter(fourth.viewer, as: "iPad", with: never)
    }
    fourth.close()
    await servedFourth
    clock.advance(by: .seconds(30))
    let invite = try #require(await service.newInvite())
    let refused = Link.memoryPair(viewer: phone, host: invite.keyHash)
    async let servedRefused: Void = service.serve(refused.host)
    await #expect(throws: LinkError.declined("work")) {
      try await Self.enter(refused.viewer, with: invite)
    }
    refused.close()
    await servedRefused
    // A minute after the three tries, with the invite half a minute old.
    clock.advance(by: .seconds(30))
    let (viewer, host, close) = Link.memoryPair(viewer: phone, host: invite.keyHash)
    async let served: Void = service.serve(host)
    async let entered = try? Self.enter(viewer, with: invite)
    let request = try await waitForRequest(states)
    await service.decide(false, id: request.id, control: false, remember: false)
    _ = await entered
    close()
    await served
  }

  @Test("no code's invite is made once this Mac keeps too much to let a Mac in")
  func noInviteOnceFull() async throws {
    let full = Ending()
    let (service, _, _, _, _) = try make(full: full)
    #expect(await service.newInvite() != nil)
    full.finish()
    #expect(await service.newInvite() == nil)
  }

  private func make(
    advert: Advert? = Advert(name: "work", host: "work.local"),
    tailnet: Tailnet? = nil,
    locks: AsyncStream<ScreenLock> = AsyncStream { $0.finish() },
    full: Ending = Ending()
  ) throws -> (
    service: HostService, store: PairedMacsStore, clock: ManualClock, states: Recorder<HostState>, identity: Identity
  ) {
    let identity = Identity.sample("work")
    let store = PairedMacsStore(keeping: .unsaved(), seal: TestSeal.make())
    let clock = ManualClock()
    let states = Recorder<HostState>()
    let service = HostService(
      identity: identity,
      name: "work",
      store: store,
      advert: advert,
      tailnet: tailnet,
      clock: clock,
      machine: HostService.Machine(
        capturing: { _ in FakeScreen().capturing },
        posting: { FakeHands().posting },
        landing: { .refusing },
        locks: { locks }
      ),
      full: full,
      report: { states.record($0) }
    )
    return (service, store, clock, states, identity)
  }

  // A device with this invite, on a link to the Mac that showed it, hears that it ran out.
  private func expectRanOut(_ invite: Invite, on service: HostService) async {
    let (viewer, host, close) = Link.memoryPair(viewer: tablet, host: invite.keyHash)
    async let served: Void = service.serve(host)
    await #expect(throws: LinkError.inviteSpent("work", used: false)) {
      try await Self.enter(viewer, as: "iPad", with: invite)
    }
    close()
    await served
  }

  private static func enter(
    _ viewer: Link,
    as name: String = "iPhone",
    with invite: Invite?
  ) async throws(LinkError) -> String {
    try await Admission.enter(
      viewer,
      calling: "work",
      as: name,
      device: .mac,
      knowsMac: false,
      invite: invite,
      pause: ManualClock.never
    ) { _ in true }
  }

  private func waitForRequest(_ states: Recorder<HostState>) async throws -> PairingRequest {
    await eventually { states.last?.request != nil }
    return try #require(states.last?.request)
  }
}
