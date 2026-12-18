import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost

/// The shared Mac's session handing its tailnet over as it ends, against a viewer's side read by hand to the link's
/// end, so nothing sent is missed.
@Suite(.timeLimit(.minutes(1)))
struct HostSessionTailnetTests {
  // Everything the viewer's control lane still holds, read until the link ends.
  private static func rest(of viewer: Link) async -> [ControlMessage] {
    var heard: [ControlMessage] = []
    while let message = try? await viewer.control.receive() {
      heard.append(message)
    }
    return heard
  }

  // A session whose routes and Macs come as `routes` and `macs` say, ended once `ready` holds, with the gate let go
  // only after the viewer heard the end: what the viewer heard, and how often the Macs were read.
  private static func ended(
    routes: @escaping @Sendable () async -> [TailnetRoute]?,
    macs: @escaping @Sendable () async -> [TailnetMac]?,
    ready: @escaping @Sendable () -> Bool,
    letGo: () -> Void
  ) async throws -> [ControlMessage] {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: KeyHash.sample("work"))
    let (ended, end) = AsyncStream<Closing>.makeStream()
    async let session: Void? = try? HostSession.run(
      host,
      capturing: .still,
      posting: .still,
      mayControl: true,
      pause: ManualClock.never,
      ended: ended,
      told: { _ in },
      routes: routes,
      tailnetMacs: macs
    )
    try await viewer.control.send(.tailnetWanted(TailnetWanted()))
    await eventually { ready() }
    end.yield(.goodbye)
    var heard: [ControlMessage] = []
    while true {
      let message = try await viewer.control.receive()
      heard.append(message)
      if message == .notice(.ended) {
        break
      }
    }
    letGo()
    await settle()
    close()
    _ = await session
    return heard + (await rest(of: viewer))
  }

  @Test("routes still waited on as the session ends are never sent, nor are the tailnet's Macs read")
  func routesClosedAsItEnds() async throws {
    let route = try #require(TailnetRoute(.ipv4, bytes: [100, 64, 0, 1]))
    let (gate, open) = AsyncStream<Void>.makeStream()
    let asked = Mutex(false)
    let macsRead = Mutex(0)
    let heard = try await Self.ended(
      routes: {
        asked.withLock { $0 = true }
        for await _ in gate {}
        return [route]
      },
      macs: {
        macsRead.withLock { $0 += 1 }
        return []
      },
      ready: { asked.withLock { $0 } },
      letGo: { open.finish() }
    )
    #expect(!heard.contains(.routes(Routes(firstOf: [route]))))
    #expect(macsRead.withLock { $0 } == 0)
  }

  @Test("the tailnet's Macs still being read as the session ends are never sent")
  func macsClosedAsItEnds() async throws {
    let route = try #require(TailnetRoute(.ipv4, bytes: [100, 64, 0, 1]))
    let address = try #require(TailnetRoute.address("100.64.0.2"))
    let studio = try #require(TailnetMac(name: "studio", route: address))
    let (gate, open) = AsyncStream<Void>.makeStream()
    let reading = Mutex(false)
    let heard = try await Self.ended(
      routes: { [route] },
      macs: {
        reading.withLock { $0 = true }
        for await _ in gate {}
        return [studio]
      },
      ready: { reading.withLock { $0 } },
      letGo: { open.finish() }
    )
    #expect(heard.contains(.routes(Routes(firstOf: [route]))))
    #expect(!heard.contains(.tailnetMacs(TailnetMacs(firstOf: [studio]))))
  }

  @Test("no routes, as Tailscale gave none, means the viewer's ask for the tailnet's Macs is never read")
  func noRoutesNoMacs() async throws {
    let macsRead = Mutex(0)
    let asked = Mutex(false)
    let heard = try await Self.ended(
      routes: {
        asked.withLock { $0 = true }
        return nil
      },
      macs: {
        macsRead.withLock { $0 += 1 }
        return []
      },
      ready: { asked.withLock { $0 } },
      letGo: {}
    )
    #expect(!heard.contains { if case .tailnetMacs = $0 { true } else { false } })
    #expect(macsRead.withLock { $0 } == 0)
  }
}
