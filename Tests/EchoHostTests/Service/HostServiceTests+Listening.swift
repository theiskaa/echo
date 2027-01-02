import EchoLink
import EchoTestClock
import EchoTestSupport
import Synchronization
import Testing

@testable import EchoHost

extension HostServiceTests {
  @Test("a port a copy of Echo quitting still holds is listened on again until it is let go")
  func listensOnceLetGo() async throws {
    let tries = Mutex(0)
    let (service, _, clock, _) = try make(listen: { _, _, _ throws(LinkError) in
      let tried = tries.withLock {
        $0 += 1
        return $0
      }
      guard tried > 2 else {
        throw .cantListen
      }
      try? await ManualClock.never(.seconds(1))
      throw .closed
    })
    let running = Task { try await service.run() }
    for tried in 1...2 {
      await eventually { tries.withLock { $0 } == tried && clock.sleeping == 1 }
      clock.advance(by: HostService.listenRetry)
    }
    await eventually { tries.withLock { $0 } == 3 }
    running.cancel()
    await #expect(throws: LinkError.closed) { try await running.value }
  }

  @Test("a port that stays held is said once listening was tried for a while, never left silent")
  func cantListenSaid() async throws {
    let tries = Mutex(0)
    let (service, _, clock, _) = try make(listen: { _, _, _ throws(LinkError) in
      tries.withLock { $0 += 1 }
      throw .cantListen
    })
    let running = Task { try await service.run() }
    for tried in 1..<HostService.listenTries {
      await eventually { tries.withLock { $0 } == tried && clock.sleeping == 1 }
      clock.advance(by: HostService.listenRetry)
    }
    await #expect(throws: LinkError.cantListen) { try await running.value }
    #expect(tries.withLock { $0 } == HostService.listenTries)
  }

  @Test("a listener that ran a while before it failed has all its tries again, so outages far apart never add up")
  func triesStartAgain() async throws {
    let tries = Mutex(0)
    let clock = Mutex<ManualClock?>(nil)
    let (service, _, manual, _) = try make(listen: { _, _, _ throws(LinkError) in
      let tried = tries.withLock {
        $0 += 1
        return $0
      }
      // Every other listen runs a minute first, as one that failed long after it began.
      if tried.isMultiple(of: 2) {
        clock.withLock { $0 }?
          .advance(by: .seconds(60))
      }
      throw .cantListen
    })
    clock.withLock { $0 = manual }
    let running = Task { try await service.run() }
    for tried in 1..<(2 * HostService.listenTries) {
      await eventually { tries.withLock { $0 } == tried && manual.sleeping == 1 }
      manual.advance(by: HostService.listenRetry)
    }
    await eventually { tries.withLock { $0 } == 2 * HostService.listenTries }
    #expect(manual.sleeping == 1)
    running.cancel()
    await #expect(throws: LinkError.closed) { try await running.value }
  }

  @Test("sharing says it listens only once its listener has opened on the port")
  func saysListening() async throws {
    let (service, _, _, states) = try make(listen: { _, _, opened throws(LinkError) in
      opened()
      try? await ManualClock.never(.seconds(1))
      throw .closed
    })
    // Unstructured: the service listens until the test cancels it.
    let running = Task { try await service.run() }
    await eventually { states.all.contains { $0.isListening } }
    running.cancel()
    await #expect(throws: LinkError.closed) { try await running.value }
  }

  @Test("sharing whose listener failed says it no longer listens while it tries again")
  func saysNotListening() async throws {
    let (failing, fail) = AsyncStream<Void>.makeStream()
    let (service, _, clock, states) = try make(listen: { _, _, opened throws(LinkError) in
      opened()
      for await _ in failing {
        break
      }
      throw .cantListen
    })
    // Unstructured: the service listens until the test cancels it.
    let running = Task { try await service.run() }
    await eventually { states.all.last?.isListening == true }
    fail.yield()
    await eventually { clock.sleeping == 1 }
    #expect(states.all.last?.isListening == false)
    running.cancel()
    await #expect(throws: LinkError.closed) { try await running.value }
  }

  @Test("sharing that can't listen never says it listens")
  func neverSaysListening() async throws {
    let (service, _, clock, states) = try make(listen: { _, _, _ throws(LinkError) in
      throw .cantListen
    })
    // Unstructured: the service tries to listen while the test moves its clock.
    let running = Task { try await service.run() }
    for _ in 1..<HostService.listenTries {
      await eventually { clock.sleeping == 1 }
      clock.advance(by: HostService.listenRetry)
    }
    await #expect(throws: LinkError.cantListen) { try await running.value }
    #expect(!states.all.contains { $0.isListening })
  }

  @Test("the picture's tools are made ready once, when sharing first listens, not each time the port opens again")
  func warmsOnce() async throws {
    let (warmed, warm) = AsyncStream<Void>.makeStream()
    let (service, _, _, _) = try make(warm: { warm.yield() })
    for _ in 1...10 {
      await service.listened()
    }
    var times = warmed.makeAsyncIterator()
    _ = await times.next()
    // As many turns at the tools' own priority as the port opened: any asked again had theirs.
    for _ in 1...10 {
      await Task.detached(priority: .utility) {}
        .value
    }
    warm.finish()
    #expect(await times.next() == nil)
  }

  @Test("a visit doesn't wait for the picture's tools to be ready")
  func warmingHoldsNoVisit() async throws {
    let (held, letGo) = AsyncStream<Void>.makeStream()
    defer { letGo.finish() }
    let (service, store, _, _) = try make(warm: { for await _ in held {} })
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    await service.listened()
    let name = try await serving(service) { viewer in try await Self.enter(viewer) }
    #expect(name == "work")
  }

  @Test("a Mac arriving while this copy waits to take over from the one an update replaces is turned away unspoken")
  func arrivingWhileHeld() async throws {
    let (service, store, _, states) = try make()
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    await service.hold(true)
    let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let served: Void = service.arrived(host)
    await #expect(throws: LinkError.self) {
      try await Self.enter(viewer)
    }
    close()
    await served
    #expect(states.all.allSatisfy { $0.viewer == nil })
  }
}
