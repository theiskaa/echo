import EchoLink
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost

extension HostServiceTests {
  @Test("another viewer's session ends the older one, which is told it ended rather than left to reconnect")
  func newerSession() async throws {
    let (service, store, _, states) = try make()
    let otherKey = KeyHash.sample("other")
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    try await store.remember(PairedMac(name: "Studio", address: nil, key: otherKey, mayConnectHere: true))
    let older = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let servedOlder: Void = service.serve(older.host)
    _ = try await Self.enter(older.viewer)
    await eventually { states.last?.viewer != nil }
    let newer = Link.memoryPair(viewer: otherKey, host: hostKey)
    async let servedNewer: Void = service.serve(newer.host)
    _ = try await Self.enter(newer.viewer, as: "Studio")
    var told = false
    while !told {
      guard case .notice(let notice) = try await older.viewer.control.receive() else {
        continue
      }
      told = notice == .ended
    }
    older.close()
    await servedOlder
    newer.close()
    await servedNewer
    #expect(told)
  }

  @Test("the same viewer back on a new link takes its running picture, kept as its old session ended")
  func sameViewerAgain() async throws {
    let screen = FakeScreen(keeps: true)
    let (service, store, _, states) = try make(screen: screen)
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    let older = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let servedOlder: Void = service.serve(older.host)
    _ = try await Self.enter(older.viewer)
    await eventually { states.last?.viewer != nil }
    let newer = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let servedNewer: Void = service.serve(newer.host)
    _ = try await Self.enter(newer.viewer)
    await servedOlder
    await eventually { screen.handedOver.withLock { $0 } == 1 }
    #expect(screen.kept.withLock { $0 } == 1)
    #expect(!screen.finished.withLock { $0 })
    older.close()
    newer.close()
    await servedNewer
  }

  @Test("a picture kept for a viewer that doesn't come back stops once its time runs out")
  func keptRunsOut() async throws {
    let screen = FakeScreen(keeps: true)
    let (service, store, clock, states) = try make(screen: screen)
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    _ = try await Self.enter(viewer)
    await eventually { states.last?.viewer != nil }
    close()
    await served
    #expect(screen.kept.withLock { $0 } == 1)
    #expect(!screen.finished.withLock { $0 })
    await eventually { clock.sleeping >= 1 }
    clock.advance(by: WarmCapture.keptFor)
    await eventually { screen.finished.withLock { $0 } }
    #expect(screen.handedOver.withLock { $0 } == 0)
  }

  @Test("Stop clicked while the same viewer's new session waits for the old one to let go ends the new one too")
  func stopDuringHandover() async throws {
    let (_, told, screen, states) = try await stoppedDuringHandover()
    #expect(told)
    #expect(screen.starts.withLock { $0 } == 0)
    #expect(states.last?.viewer == nil)
  }

  // The same viewer's new session waits for the old one to let go, and Stop is clicked meanwhile; both sessions are
  // over when it returns. Gives the service, whether the viewer was told the session ended, the screen and the states.
  func stoppedDuringHandover() async throws -> (HostService, Bool, FakeScreen, Recorder<HostState>) {
    let hands = FakeHands(holdsFinish: true)
    let screen = FakeScreen()
    let (service, store, _, states) = try make(hands: hands, screen: screen)
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    let older = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let servedOlder: Void = service.serve(older.host)
    _ = try await Self.enter(older.viewer)
    await eventually { states.last?.viewer != nil }
    let newer = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let servedNewer: Void = service.serve(newer.host)
    _ = try await Self.enter(newer.viewer)
    // The old session began letting go as the new one ended it, so the new one is the session running, and waits.
    await eventually { hands.finishing.withLock { $0 } == 1 }
    await service.stopSession()
    hands.letFinish()
    var told = false
    while !told {
      guard case .notice(let notice) = try await newer.viewer.control.receive() else {
        continue
      }
      told = notice == .ended
    }
    newer.close()
    await servedNewer
    older.close()
    await servedOlder
    return (service, told, screen, states)
  }

  @Test(
    "after Stop during a handover nothing is left running, so turning sharing off still returns",
    .timeLimit(.minutes(1))
  )
  func stopAfterHandoverStop() async throws {
    let (service, _, _, _) = try await stoppedDuringHandover()
    await service.stop()
  }

  @Test("turning sharing off stops a picture kept for a viewer that may yet come back")
  func sharingOffStopsKept() async throws {
    let screen = FakeScreen(keeps: true)
    let (service, store, _, states) = try make(screen: screen)
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    _ = try await Self.enter(viewer)
    await eventually { states.last?.viewer != nil }
    close()
    await served
    #expect(screen.kept.withLock { $0 } == 1)
    await service.stop()
    await eventually { screen.finished.withLock { $0 } }
    #expect(screen.handedOver.withLock { $0 } == 0)
  }
}
