import EchoLink
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoHost

/// Who may control this Mac: the person here gives it and takes it back in Settings, in the middle of a visit too.
extension HostServiceTests {
  @Test("control turned off in a visit lets go of what is held and takes no more, unlocking with it, until given back")
  func controlTakenAndGivenBack() async throws {
    let hands = FakeHands()
    hands.lock(false)
    let (service, store, _, states) = try make(hands: hands)
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    try await store.letUnlock(viewerKey, true)
    let press = try #require(Key(code: 1, down: true, modifiers: []))
    try await visiting(service) { (viewer: Link) async throws in
      try await viewer.input.send(SessionFixture.fresh(press))
      await eventually { hands.posted.withLock { $0.count } == 1 }
      try await service.letControl(viewerKey, false)
      #expect(hands.posted.withLock { $0.last } == .letGo(LetGo()))
      #expect(states.last?.viewerMayControl == false)
      #expect(try await Self.notice(on: viewer) == .watchOnly)
      try await viewer.input.send(SessionFixture.fresh(press))
      try await service.letControl(viewerKey, true)
      #expect(try await Self.notice(on: viewer) == .controlBack)
      #expect(states.last?.viewerMayControl == true)
      #expect(await service.current?.unlockGrant.isAllowed == false)
      await service.endSession()
    }
    #expect(await store.confirmed(viewerKey)?.mayUnlock == false)
  }

  @Test("a viewer back after control was turned off in its visit takes its picture, which shows the pointer now")
  func backWithoutControl() async throws {
    let screen = FakeScreen(keeps: true)
    let (service, store, _, _) = try make(screen: screen)
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    try await visiting(service) { (older: Link) async throws in
      try await service.letControl(viewerKey, false)
      #expect(try await Self.notice(on: older) == .watchOnly)
      try await visiting(service) { (newer: Link) async throws in
        #expect(try await Self.notice(on: newer) == .watchOnly)
        #expect(screen.handedOver.withLock { $0 } == 1)
        #expect(screen.pointers.last == true)
      }
    }
  }

  @Test("a yes to control for the key of a device let in once, paired meanwhile, gives its visit nothing")
  func letInOnceNeverControls() async throws {
    let (service, store, _, states) = try make()
    try await serving(service) { (viewer: Link) async throws in
      async let entered = Self.enter(viewer, knowsMac: false)
      await service.decide(true, id: try await waitForRequest(states), control: false, remember: false)
      _ = try await entered
      #expect(try await Self.notice(on: viewer) == .watchOnly)
      // As another copy of Echo would remember it while this session runs.
      try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
      try await service.letControl(viewerKey, true)
      #expect(states.last?.viewerMayControl == false)
      await service.endSession()
    }
  }

  @Test("a no to control holds for a session that begins while it still waits to be saved, though the list says yes")
  func controlNoHoldsUntilSaved() async throws {
    let (service, store, _, states) = try make()
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    await service.closeControl(viewerKey)
    try await visiting(service) { (viewer: Link) async throws in
      #expect(try await Self.notice(on: viewer) == .watchOnly)
      #expect(states.last?.viewerMayControl == false)
      await service.endSession()
    }
  }

  // The next notice about control the shared Mac tells, skipping its other messages.
  private static func notice(on viewer: Link) async throws -> Notice {
    try await SessionFixture.next(on: viewer) { message in
      guard case .notice(let notice) = message, [.watchOnly, .controlBack, .accessibilityOff].contains(notice) else {
        return nil
      }
      return notice
    }
  }
}
