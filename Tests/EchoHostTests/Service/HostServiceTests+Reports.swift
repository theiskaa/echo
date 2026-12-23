import EchoLink
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost

extension HostServiceTests {
  @Test("the shared Mac's state says the picture or control is blocked for the session that hit it, and clears with it")
  func blocked() async throws {
    let hands = FakeHands(allowed: false)
    let screen = FakeScreen()
    let (service, store, clock, states) = try make(hands: hands, screen: screen)
    try await store.remember(
      PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true, mayControl: true)
    )
    try await visiting(service) { _ in
      await eventually { states.last?.controlBlocked == true }
      #expect(states.last?.pictureBlocked == false)
      screen.stop(with: .screenRecordingOff)
      await eventually { states.last?.pictureBlocked == true }
      hands.allowed.withLock { $0 = true }
      // The clock probes and the next look at Accessibility, a second on.
      await eventually { clock.sleeping >= 2 }
      clock.advance(by: .seconds(1))
      await eventually { states.last?.controlBlocked == false }
      #expect(states.last?.pictureBlocked == true)
      await service.endSession()
      #expect(states.last?.pictureBlocked == false)
      #expect(states.last?.controlBlocked == false)
    }
  }

  @Test("a notice a session sends while it says goodbye, once ended here, marks nothing blocked")
  func blockedAfterEnd() async throws {
    let hands = FakeHands()
    let (service, store, clock, states) = try make(hands: hands)
    try await store.remember(
      PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true, mayControl: true)
    )
    try await visiting(service) { viewer in
      // The probes wait on the clock, and the next look at Accessibility a second on.
      await eventually { clock.sleeping >= 2 }
      clock.advance(by: .milliseconds(600))
      hands.allowed.withLock { $0 = false }
      await service.endSession()
      // Ended, the session says goodbye and gives the viewer half a second, while Accessibility is looked at again.
      await eventually { clock.sleeping >= 3 }
      clock.advance(by: .milliseconds(400))
      var heard = false
      while !heard {
        guard case .notice(let notice) = try await viewer.control.receive() else {
          continue
        }
        heard = notice == .accessibilityOff
      }
    }
    #expect(states.all.allSatisfy { $0.viewer != nil || !$0.controlBlocked })
  }

  @Test("the state says how this Mac's screen stands with the Mac that came in, and until its session ends")
  func screenStands() async throws {
    let told: [ScreenLock] = [.away, .unlocked, .locked]
    let asked = Mutex(0)
    // The next is asked for only once the one before it has been taken in.
    let locks = AsyncStream<ScreenLock> {
      asked.withLock {
        $0 += 1
        return $0 > told.count ? nil : told[$0 - 1]
      }
    }
    let (service, store, _, states) = try make(locks: locks)
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    try await visiting(service) { _ in
      await eventually { asked.withLock { $0 } > told.count }
      let visited = states.all.drop { $0.viewer == nil }
      #expect(visited.map(\.lock) == told)
      await service.endSession()
      #expect(states.last?.lock == .unlocked)
    }
  }

  @Test("this Mac's routes go to every viewer once a session, each from an ask made after it was let in")
  func routes() async throws {
    let route = try #require(TailnetRoute(.ipv4, bytes: [100, 64, 0, 1]))
    let asked = Mutex(0)
    let tailnet = Tailnet(
      macs: { [] },
      answer: {
        asked.withLock { $0 += 1 }
        return TailnetAnswer(routes: [route])
      }
    )
    let (service, store, clock, _) = try make(tailnet: tailnet)
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    for (wait, asks) in [(Duration.zero, 1), (.seconds(30), 2), (.seconds(31), 3)] {
      clock.advance(by: wait)
      let (viewer, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
      async let served: Void = service.serve(host)
      _ = try await Self.enter(viewer)
      var told: Routes?
      while told == nil {
        if case .routes(let routes) = try await viewer.control.receive() {
          told = routes
        }
      }
      #expect(told?.list == [route])
      #expect(asked.withLock { $0 } == asks)
      close()
      await served
    }
  }

  @Test("a session that ends while Tailscale is asked stops waiting, and the next one waits for an ask made after it")
  func routesCutShort() async throws {
    let route = try #require(TailnetRoute(.ipv4, bytes: [100, 64, 0, 1]))
    let asked = Mutex(0)
    let (answering, answer) = AsyncStream<Void>.makeStream()
    let tailnet = Tailnet(
      macs: { [] },
      answer: {
        asked.withLock { $0 += 1 }
        for await _ in answering {}
        // As Tailscale's own ask does, one cancelled has nothing to say.
        return TailnetAnswer(routes: Task.isCancelled ? [] : [route])
      }
    )
    let (service, store, _, _) = try make(tailnet: tailnet)
    try await store.remember(PairedMac(name: "Home", address: nil, key: viewerKey, mayConnectHere: true))
    let first = Link.memoryPair(viewer: viewerKey, host: hostKey)
    async let firstServed: Void = service.serve(first.host)
    _ = try await Self.enter(first.viewer)
    await eventually { asked.withLock { $0 } == 1 }
    first.close()
    await firstServed
    try await visiting(service) { viewer in
      answer.finish()
      var told: Routes?
      while told == nil {
        if case .routes(let routes) = try await viewer.control.receive() {
          told = routes
        }
      }
      #expect(told?.list == [route])
      #expect(asked.withLock { $0 } == 2)
    }
  }
}
