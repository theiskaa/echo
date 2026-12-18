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

  @Test("a viewer that leaves while its session is made ready never ends the session running", .timeLimit(.minutes(1)))
  func leftWhileMadeReady() async throws {
    let made = Mutex(0)
    let (reached, gate) = (Ending(), Ending())
    let (service, store, _, states) = try make(beforePosting: {
      guard
        made.withLock({ made in
          made += 1
          return made == 2
        })
      else {
        return
      }
      reached.finish()
      await gate.wait()
    })
    let otherKey = KeyHash.sample("other")
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    try await store.remember(PairedMac(name: "Studio", address: nil, key: otherKey, mayConnectHere: true))
    let older = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let servedOlder: Void = service.serve(older.host)
    _ = try await Self.enter(older.viewer)
    _ = try await SessionFixture.next(on: older.viewer) { message -> Bool? in
      guard case .displays = message else {
        return nil
      }
      return true
    }
    let newer = Link.memoryPair(viewer: otherKey, host: hostKey)
    async let servedNewer: Void = service.serve(newer.host)
    _ = try await Self.enter(newer.viewer, as: "Studio")
    await reached.wait()
    newer.close()
    gate.finish()
    await servedNewer
    #expect(states.last?.viewer == "Home")
    older.close()
    await servedOlder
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

  @Test("Stop clicked while a session waits for another viewer's kept picture to stop ends it before it starts")
  func stopWhileUnfitStops() async throws {
    let keptStops = Release()
    let screen = FakeScreen(keeps: true, keptStops: keptStops)
    let screens = Recorder<FakeScreen>()
    let (service, store, _, states) = try make(screen: screen, screens: screens)
    let otherKey = KeyHash.sample("other")
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    try await store.remember(PairedMac(name: "Studio", address: nil, key: otherKey, mayConnectHere: true))
    let older = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let servedOlder: Void = service.serve(older.host)
    _ = try await Self.enter(older.viewer)
    await eventually { states.last?.viewer != nil }
    // Left without a goodbye: its picture is kept for it.
    older.close()
    await servedOlder
    #expect(screen.kept.withLock { $0 } == 1)
    let newer = Link.memoryPair(viewer: otherKey, host: hostKey)
    async let servedNewer: Void = service.serve(newer.host)
    _ = try await Self.enter(newer.viewer, as: "Studio")
    // The other viewer's picture doesn't fit, so the new session waits for it to stop, and Stop is clicked meanwhile.
    await screen.keptStopping.until { !screen.keptStopping.all.isEmpty }
    await service.stopSession()
    keptStops.open()
    let ended = try await SessionFixture.next(on: newer.viewer) { message in
      if case .notice(let notice) = message { notice } else { nil }
    }
    newer.close()
    await servedNewer
    #expect(ended == .ended)
    #expect(screens.all.count == 1)
    #expect(screen.handedOver.withLock { $0 } == 0)
  }

  @Test("sharing turned off while a session waits for another viewer's kept picture to stop ends it before it starts")
  func sharingOffWhileUnfitStops() async throws {
    let keptStops = Release()
    let screen = FakeScreen(keeps: true, keptStops: keptStops)
    let screens = Recorder<FakeScreen>()
    let (service, store, _, states) = try make(screen: screen, screens: screens)
    let otherKey = KeyHash.sample("other")
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    try await store.remember(PairedMac(name: "Studio", address: nil, key: otherKey, mayConnectHere: true))
    let older = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let servedOlder: Void = service.serve(older.host)
    _ = try await Self.enter(older.viewer)
    await eventually { states.last?.viewer != nil }
    older.close()
    await servedOlder
    let newer = Link.memoryPair(viewer: otherKey, host: hostKey)
    async let servedNewer: Void = service.serve(newer.host)
    _ = try await Self.enter(newer.viewer, as: "Studio")
    // The kept picture stops once turning sharing off began: the session it held up never starts.
    await screen.keptStopping.until { !screen.keptStopping.all.isEmpty }
    async let stopped: Void = service.stop()
    await eventually { states.last?.viewer == nil }
    keptStops.open()
    let ended = try await SessionFixture.next(on: newer.viewer) { message in
      if case .notice(let notice) = message { notice } else { nil }
    }
    newer.close()
    await servedNewer
    await stopped
    #expect(ended == .ended)
    #expect(screens.all.count == 1)
    #expect(screen.handedOver.withLock { $0 } == 0)
  }

  @Test("a picture being kept as its viewer is forgotten here stops, never waiting out its time for nobody")
  func forgottenWhileKept() async throws {
    let keepings = Release()
    let screen = FakeScreen(keeps: true, keepings: keepings)
    let (service, store, _, states) = try make(screen: screen)
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    _ = try await Self.enter(viewer)
    await eventually { states.last?.viewer != nil }
    // Left without a goodbye, so its picture is kept; the viewer is forgotten while the keeping takes its time.
    close()
    await screen.keeping.until { !screen.keeping.all.isEmpty }
    try await service.stopAllowing(viewerKey)
    keepings.open()
    await served
    await screen.keptStopping.until { !screen.keptStopping.all.isEmpty }
    #expect(screen.kept.withLock { $0 } == 1)
  }

  @Test("a picture whose viewer's Forget began before the session ended is never kept, though the list still allows it")
  func forgetBeganBeforeRetiring() async throws {
    let screen = FakeScreen(keeps: true)
    let (service, store, _, states) = try make(screen: screen)
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.serve(host)
    _ = try await Self.enter(viewer)
    await eventually { states.last?.viewer != nil }
    // As a Forget stands while it waits to save the list: its leave taken back, the list not yet changed.
    service.revocations.revoke(viewerKey)
    close()
    await served
    await eventually { screen.finished.withLock { $0 } }
    #expect(screen.kept.withLock { $0 } == 0)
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

  @Test("a session that never started keeps the one after it from posting until the one before it has let go")
  func letGoAcrossUnstarted() async throws {
    let hands = FakeHands(holdsFinish: true)
    let screens = Recorder<FakeScreen>()
    let (service, store, clock, states) = try make(hands: hands, screens: screens)
    let (studio, office) = (KeyHash.sample("studio"), KeyHash.sample("office"))
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    try await store.remember(PairedMac(name: "Studio", address: nil, key: studio, mayConnectHere: true))
    try await store.remember(PairedMac(name: "Office", address: nil, key: office, mayConnectHere: true))
    let first = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let servedFirst: Void = service.serve(first.host)
    // Whatever the test does, the first lets go in the end, so its session never outlives the test.
    defer { hands.letFinish() }
    _ = try await Self.enter(first.viewer)
    await eventually { states.last?.viewer != nil }
    // The second ends the first, which goes on holding what it pressed; only its letting go is held.
    let second = Link.memoryPair(viewer: studio, host: hostKey)
    async let servedSecond: Void = service.serve(second.host)
    _ = try await Self.enter(second.viewer, as: "Studio")
    await eventually { hands.waitingFinishes == 1 }
    hands.passLaterFinishes()
    // The third ends the second while it still waits for the first, so the second never starts.
    let third = Link.memoryPair(viewer: office, host: hostKey)
    async let servedThird: Void = service.serve(third.host)
    _ = try await Self.enter(third.viewer, as: "Office")
    await clock.until(asleep: HostService.keptWait, HostService.keptWait)
    clock.advance(by: HostService.keptWait)
    _ = try await SessionFixture.next(on: second.viewer) { if case .notice(.ended) = $0 { true } else { nil } }
    second.close()
    _ = try await SessionFixture.next(on: third.viewer) { if case .displays = $0 { true } else { nil } }
    try await Self.heldBack(on: third.viewer, by: hands, screen: try #require(screens.last))
    _ = try await SessionFixture.next(on: first.viewer) { if case .notice(.ended) = $0 { true } else { nil } }
    first.close()
    third.close()
    await servedFirst
    await servedSecond
    await servedThird
  }

  @Test("a session seated once the one between ended without starting still waits for the one before to let go")
  func letGoAcrossGap() async throws {
    let hands = FakeHands(holdsFinish: true)
    let screens = Recorder<FakeScreen>()
    let (service, store, clock, states) = try make(hands: hands, screens: screens)
    let (studio, office) = (KeyHash.sample("studio"), KeyHash.sample("office"))
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    try await store.remember(PairedMac(name: "Studio", address: nil, key: studio, mayConnectHere: true))
    try await store.remember(PairedMac(name: "Office", address: nil, key: office, mayConnectHere: true))
    let first = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let servedFirst: Void = service.serve(first.host)
    // Whatever the test does, the first lets go in the end, so its session never outlives the test.
    defer { hands.letFinish() }
    _ = try await Self.enter(first.viewer)
    await eventually { states.last?.viewer != nil }
    // The second ends the first, which goes on holding what it pressed; only its letting go is held.
    let second = Link.memoryPair(viewer: studio, host: hostKey)
    async let servedSecond: Void = service.serve(second.host)
    _ = try await Self.enter(second.viewer, as: "Studio")
    await eventually { hands.waitingFinishes == 1 }
    hands.passLaterFinishes()
    // Ended from here while it waits for the first, the second never starts, and no session runs.
    await clock.until(asleep: HostService.keptWait)
    await service.endSession()
    clock.advance(by: HostService.keptWait)
    _ = try await SessionFixture.next(on: second.viewer) { if case .notice(.ended) = $0 { true } else { nil } }
    second.close()
    await servedSecond
    await eventually { states.last?.viewer == nil }
    // The third comes in the gap.
    let third = Link.memoryPair(viewer: office, host: hostKey)
    async let servedThird: Void = service.serve(third.host)
    _ = try await Self.enter(third.viewer, as: "Office")
    _ = try await SessionFixture.next(on: third.viewer) { if case .displays = $0 { true } else { nil } }
    try await Self.heldBack(on: third.viewer, by: hands, screen: try #require(screens.last))
    _ = try await SessionFixture.next(on: first.viewer) { if case .notice(.ended) = $0 { true } else { nil } }
    first.close()
    third.close()
    await servedFirst
    await servedThird
  }

  // A key the viewer sends is held back while the first session's letting go is, the frame acknowledged after it on
  // the same lane saying it was read, and posted once it lets go.
  private static func heldBack(on viewer: Link, by hands: FakeHands, screen: FakeScreen) async throws {
    let key = InputMessage.key(try #require(Key(code: 1, down: true, modifiers: [])))
    let before = hands.posted.withLock { $0.count }
    try await viewer.input.send(key.stamped(HostTime.now()))
    try await viewer.input.send(.frameAck(FrameAck(id: 1, received: 1)))
    await eventually { screen.acknowledged.withLock { $0 } == 1 }
    #expect(hands.posted.withLock { $0.count } == before)
    hands.letFinish()
    await eventually {
      try? await viewer.input.send(key.stamped(HostTime.now()))
      return hands.posted.withLock { $0.count } > before
    }
    #expect(hands.posted.withLock { $0.count } > before)
  }
}
