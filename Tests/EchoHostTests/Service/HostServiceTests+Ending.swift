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
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    _ = try await Self.enter(viewer)
    await eventually { states.last?.viewer != nil }
    await service.endSession()
    var told = false
    while !told {
      guard case .notice(let notice) = try await viewer.control.receive() else {
        continue
      }
      told = notice == .ended
    }
    close()
    await served
    #expect(told)
  }

  @Test("an update waits for the connected Mac to finish, and for its viewer to stop coming back, to close sharing")
  func updateWaitsForSession() async throws {
    let (service, store, clock, states) = try make()
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    _ = try await Self.enter(viewer)
    await eventually { states.last?.viewer != nil }
    #expect(await service.closeIfIdle() == .retry(after: IdleRule.busyRetry))
    close()
    await served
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
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    _ = try await Self.enter(viewer)
    await eventually { states.last?.viewer != nil }
    await service.stopSession()
    close()
    await served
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
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    #expect(await service.closeIfIdle() == .closed)
    #expect(try await Self.enter(viewer) == "work")
    var told = false
    do {
      while !told {
        if case .notice(let notice) = try await viewer.control.receive() {
          told = notice == .ended
        }
      }
    } catch {}
    #expect(!told)
    close()
    await served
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
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    async let entered = try? Self.enter(viewer, knowsMac: false)
    let code = try await waitForRequest(states)
    await service.decide(false, id: code, control: false, remember: false)
    _ = await entered
    // The Mac read the no but hasn't let go: sharing waits for it to.
    await clock.until(asleep: HostSession.goodbye)
    #expect(await service.closeIfIdle() == .retry(after: IdleRule.busyRetry))
    close()
    await served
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
    var told = false
    while !told {
      guard case .notice(let notice) = try await viewer.control.receive() else {
        continue
      }
      told = notice == .ended
    }
    close()
    await stopped
    await served
    #expect(states.last?.viewer == nil)
  }

  @Test("forgetting the connected Mac ends its session")
  func forgetEnds() async throws {
    let (service, store, _, states) = try make()
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    _ = try await Self.enter(viewer)
    await eventually { states.last?.viewer != nil }
    try await service.stopAllowing(viewerKey)
    close()
    await served
    #expect(states.last?.viewer == nil)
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
    var told = false
    while !told {
      guard case .notice(let notice) = try await again.viewer.control.receive() else {
        continue
      }
      told = notice == .ended
    }
    again.close()
    await servedAgain
    #expect(told)
    clock.advance(by: .seconds(130))
    let late = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let servedLate: Void = service.serve(late.host)
    _ = try await Self.enter(late.viewer)
    var toldLate = false
    while !toldLate {
      guard case .notice(let notice) = try await late.viewer.control.receive() else {
        continue
      }
      toldLate = notice == .ended
    }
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
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    _ = try await Self.enter(viewer)
    await eventually { states.last?.viewer != nil }
    await service.endSession()
    #expect(states.last?.viewer == nil)
    var told = false
    while !told {
      guard case .notice(let notice) = try await viewer.control.receive() else {
        continue
      }
      told = notice == .ended
    }
    let before = hands.posted.withLock { $0.count }
    let key = InputMessage.key(try #require(Key(code: 1, down: true, modifiers: [])))
    try? await viewer.input.send(key.stamped(HostTime.now()))
    close()
    await served
    #expect(hands.posted.withLock { $0.count } == before)
  }

  @Test("Stop cuts the input queued here before it waits on anything, so no key waiting goes as it ends")
  func stopCutsBeforeWaiting() async throws {
    let hands = FakeHands(holdsFinish: true)
    let (service, store, _, states) = try make(hands: hands)
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    _ = try await Self.enter(viewer)
    await eventually { states.last?.viewer != nil }
    await service.stopSession()
    await eventually { hands.finishing.withLock { $0 } == 1 }
    #expect(hands.cuts.withLock { $0.finishingAtFirst } == 0)
    hands.letFinish()
    close()
    await served
  }

  @Test("a Mac let in while sharing is being turned off is told it ended, and never starts a session")
  func arrivesWhileClosing() async throws {
    let (service, store, _, states) = try make()
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    await service.stop()
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    _ = try await Self.enter(viewer)
    var told = false
    while !told {
      guard case .notice(let notice) = try await viewer.control.receive() else {
        continue
      }
      told = notice == .ended
    }
    close()
    await served
    #expect(states.all.allSatisfy { $0.viewer == nil })
  }
}
