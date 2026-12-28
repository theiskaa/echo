import EchoLink
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost

extension HostServiceTests {
  @Test("Stop ends the session for good: the viewer is told it ended, so it never connects again by itself")
  func stopTells() async throws {
    let (service, store, _, states) = try make()
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    let told = try await visiting(service, waitingFor: states) { viewer in
      await service.endSession()
      let told = try await Self.toldEnded(viewer)
      return told
    }
    #expect(told)
  }

  @Test("an update waits for the connected Mac to finish, and for its viewer to stop coming back, to close sharing")
  func updateWaitsForSession() async throws {
    let (service, store, clock, states) = try make()
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    try await visiting(service, waitingFor: states) { _ in
      #expect(await service.closeIfIdle() == .retry(after: IdleRule.busyRetry))
    }
    clock.advance(by: ComeBack.within - .seconds(1))
    #expect(await service.closeIfIdle() == .retry(after: .seconds(1)))
    clock.advance(by: .seconds(1))
    #expect(await service.closeIfIdle() == .closed)
    let lettings = states.all.filter { $0.viewer != nil }.count
    let again = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let servedAgain: Void = service.serve(again.host)
    _ = try? await Self.enter(again.viewer)
    again.close()
    await servedAgain
    #expect(states.all.filter { $0.viewer != nil }.count == lettings)
  }

  @Test("an update waits out a Stop still turning its Mac away, past the time a viewer tries to come back")
  func updateWaitsOutStop() async throws {
    let (service, store, clock, states) = try make()
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    try await visiting(service, waitingFor: states) { _ in
      await service.stopSession()
    }
    clock.advance(by: .seconds(125))
    #expect(await service.closeIfIdle() == .retry(after: .seconds(25)))
    clock.advance(by: .seconds(5))
    #expect(await service.closeIfIdle() == .retry(after: .seconds(20)))
    clock.advance(by: .seconds(20))
    #expect(await service.closeIfIdle() == .closed)
  }

  @Test("a Mac arriving once sharing closed for an update is turned away before a word, never told it was stopped")
  func arrivingWhileUpdating() async throws {
    let (service, store, _, states) = try make()
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    #expect(await service.closeIfIdle() == .closed)
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.arrived(host)
    await #expect(throws: LinkError.self) {
      try await Self.enter(viewer)
    }
    close()
    await served
    #expect(states.all.allSatisfy { $0.viewer == nil })
  }

  @Test("a paired Mac whose hello comes once sharing closed for an update is let in, then let go without a word")
  func helloAfterClosing() async throws {
    let (service, store, _, states) = try make()
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    try await serving(service) { (viewer: Link) async throws in
      #expect(await service.closeIfIdle() == .closed)
      #expect(try await Self.enter(viewer) == "work")
      let told = (try? await Self.toldEnded(viewer)) ?? false
      #expect(!told)
    }
    await service.stop()
    #expect(states.all.allSatisfy { $0.viewer == nil })
  }

  @Test("a Mac not paired here, welcomed just before sharing closed for an update, is let go without being told no")
  func pairingAfterClosing() async throws {
    let (service, _, _, states) = try make()
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    try await viewer.control.send(.hello(Hello(name: "Home", device: .mac)))
    guard case .welcome(let welcome) = try await viewer.control.receive(), !welcome.paired else {
      Issue.record("The Mac wasn't welcomed as a new one")
      return
    }
    #expect(await service.closeIfIdle() == .closed)
    let commitment = PairingCode.commitment(to: PairingBytes(InlineArray(repeating: 7)))
    try await viewer.control.send(.pairCommit(PairCommit(commitment: commitment)))
    await #expect(throws: LinkError.closed) {
      try await viewer.control.receive()
    }
    close()
    await served
    #expect(states.all.allSatisfy { $0.request == nil })
  }

  @Test("a no the person gave keeps sharing open for an update until its Mac has read it, or the wait for that ends")
  func declineDelivered() async throws {
    let (service, _, clock, states) = try make()
    try await serving(service) { viewer in
      async let entered = try? Self.enter(viewer, knowsMac: false)
      let code = try await waitForRequest(states)
      await service.decide(false, id: code, control: false, remember: false)
      _ = await entered
      // The Mac read the no but hasn't let go: sharing waits for it to.
      await clock.until(asleep: HostSession.goodbye)
      #expect(await service.closeIfIdle() == .retry(after: IdleRule.busyRetry))
    }
    #expect(await service.closeIfIdle() == .closed)
  }

  @Test("turning sharing off ends the session for good: the viewer is told, and stop returns once it is over")
  func sharingOff() async throws {
    let (service, store, _, states) = try make()
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    _ = try await Self.enter(viewer)
    await eventually { states.last?.viewer != nil }
    async let stopped: Void = service.stop()
    _ = try await Self.toldEnded(viewer)
    close()
    await stopped
    await served
    #expect(states.last?.viewer == nil)
  }

  @Test("another account coming in front ends the session, its viewer told why just before the goodbye")
  func otherAccount() async throws {
    let (service, store, _, states) = try make()
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    _ = try await Self.enter(viewer)
    await eventually { states.last?.viewer != nil }
    async let stopped: Void = service.stop(otherAccount: true)
    var heard: [ControlMessage] = []
    while heard.last != .notice(.ended) {
      heard.append(try await viewer.control.receive())
    }
    close()
    await stopped
    await served
    #expect(heard.dropLast().last == .otherAccount(OtherAccount()))
    #expect(states.last?.viewer == nil)
  }

  @Test("a viewer let in just as another account came in front is told why too")
  func otherAccountTurnsAway() async throws {
    let (service, store, _, _) = try make()
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    await service.stop(otherAccount: true)
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    _ = try await Self.enter(viewer)
    var heard: [ControlMessage] = []
    while heard.last != .notice(.ended) {
      heard.append(try await viewer.control.receive())
    }
    close()
    await served
    #expect(heard.dropLast().last == .otherAccount(OtherAccount()))
  }

  @Test("forgetting the connected Mac ends its session")
  func forgetEnds() async throws {
    let (service, store, _, states) = try make()
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    try await visiting(service, waitingFor: states) { _ in
      try await service.stopAllowing(viewerKey)
    }
    #expect(states.last?.viewer == nil)
  }

  @Test("forgetting the connected Mac ends its session before the list is saved, also when it can't be")
  func forgetEndsUnsaved() async throws {
    let kept = Mutex<Data?>(nil)
    let states = Recorder<HostState>()
    let endedFirst = Recorder<Bool>()
    let keeping = ListKeeping(
      read: { kept.withLock { $0.map { .found($0) } ?? .absent } },
      write: { data throws(LinkError) in
        guard kept.withLock({ $0 }) != nil else {
          kept.withLock { $0 = data }
          return
        }
        endedFirst.record(states.last?.viewer == nil)
        throw .pairedMacsUnsaved
      }
    )
    let (service, store, _, _) = try make(keeping: keeping, states: states)
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    try await visiting(service, waitingFor: states) { _ in
      _ = await #expect(throws: LinkError.pairedMacsUnsaved) {
        try await service.stopAllowing(viewerKey)
      }
    }
    #expect(Set(endedFirst.all) == [true])
  }

  @Test("a picture the person stopped in macOS ends the visit as Stop does, and its Mac is turned away")
  func stoppedInMacOS() async throws {
    let screen = FakeScreen()
    let (service, store, _, states) = try make(screen: screen)
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    let first = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(first.host)
    _ = try await Self.enter(first.viewer)
    await eventually { states.last?.viewer != nil }
    screen.stop(with: .ended)
    #expect(try await Self.toldEnded(first.viewer))
    #expect(states.last?.stops == 1)
    first.close()
    await served
    let again = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let servedAgain: Void = service.serve(again.host)
    _ = try await Self.enter(again.viewer)
    #expect(try await Self.toldEnded(again.viewer))
    again.close()
    await servedAgain
  }

  @Test("a Mac stopped whose notice was lost is told it ended when it comes back past its two minutes of tries")
  func stopHolds() async throws {
    let (service, store, clock, states) = try make()
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    let first = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let servedFirst: Void = service.serve(first.host)
    _ = try await Self.enter(first.viewer)
    await eventually { states.last?.viewer != nil }
    await service.stopSession()
    // The link drops before the notice gets through.
    first.close()
    await servedFirst
    let again = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let servedAgain: Void = service.serve(again.host)
    _ = try await Self.enter(again.viewer)
    let told = try await Self.toldEnded(again.viewer)
    again.close()
    await servedAgain
    #expect(told)
    clock.advance(by: .seconds(130))
    let late = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let servedLate: Void = service.serve(late.host)
    _ = try await Self.enter(late.viewer)
    let toldLate = try await Self.toldEnded(late.viewer)
    late.close()
    await servedLate
    #expect(toldLate)
    clock.advance(by: .seconds(21))
    let later = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let servedLater: Void = service.serve(later.host)
    _ = try await Self.enter(later.viewer)
    await eventually { states.last?.viewer == "Home" }
    #expect(states.last?.viewer == "Home")
    later.close()
    await servedLater
  }

  @Test("after Stop nothing more is posted here, and the person here sees the session end at once")
  func stopIsAtOnce() async throws {
    let hands = FakeHands()
    let (service, store, _, states) = try make(hands: hands)
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    let before = try await visiting(service, waitingFor: states) { viewer in
      await service.endSession()
      #expect(states.last?.viewer == nil)
      _ = try await Self.toldEnded(viewer)
      let before = hands.posted.withLock { $0.count }
      let key = InputMessage.key(try #require(Key(code: 1, down: true, modifiers: [])))
      try? await viewer.input.send(key.stamped(HostTime.now()))
      return before
    }
    #expect(hands.posted.withLock { $0.count } == before)
  }

  @Test("Stop cuts the input queued here before it waits on anything, so no key waiting goes as it ends")
  func stopCutsBeforeWaiting() async throws {
    let hands = FakeHands(holdsFinish: true)
    let (service, store, _, states) = try make(hands: hands)
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    try await visiting(service, waitingFor: states) { _ in
      await service.stopSession()
      await eventually { hands.finishing.withLock { $0 } == 1 }
      #expect(hands.cuts.withLock { $0.finishingAtFirst } == 0)
      hands.letFinish()
    }
  }

  @Test("a Mac let in while sharing is being turned off is told it ended, and never starts a session")
  func arrivesWhileClosing() async throws {
    let (service, store, _, states) = try make()
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    await service.stop()
    try await visiting(service) { viewer in
      _ = try await Self.toldEnded(viewer)
    }
    #expect(states.all.allSatisfy { $0.viewer == nil })
  }
}
