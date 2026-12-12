import EchoLink
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost
@testable import EchoViewer

/// A viewer once let in, against the shared Mac's own session or its side of the link read by hand.
struct TailnetHandoverTests {
  private let seal = TestSeal.make()
  private let hostKey = KeyHash.sample("work")

  private func session(tailnetMacs: (@Sendable (KeyHash, [TailnetMac]) -> Void)?) -> ViewerSession {
    ViewerSession(
      identity: Identity.sample("iPhone"),
      name: "iPhone",
      store: PairedMacsStore(keeping: .unsaved(), seal: seal),
      clock: ManualClock(),
      copied: { _ in },
      tailnetMacs: tailnetMacs,
      awake: .activities,
      report: { _ in },
      dial: { _, _, _, _, _ async throws(LinkError) in throw .closed }
    )
  }

  private func mac(_ name: String, _ last: UInt8) throws -> TailnetMac {
    let route = try #require(TailnetRoute(.ipv4, bytes: [100, 64, 0, last]))
    return try #require(TailnetMac(name: name, route: route))
  }

  // What the viewer sends on the control lane until it answers a clock probe: its reader asks for the tailnet's Macs
  // before it reads anything, and takes what comes in order, so by its reply everything before was read.
  private func heard(on host: Link) async throws -> [ControlMessage] {
    try await host.control.send(.clockProbe(ClockProbe(id: 9, sent: 1)))
    var heard: [ControlMessage] = []
    while true {
      let message = try await host.control.receive()
      if case .clockReply(let reply) = message, reply.id == 9 {
        return heard
      }
      heard.append(message)
    }
  }

  @Test("an iPhone viewer hears the shared Mac's tailnet's Macs from its session and keeps them under its key")
  func iPhoneHearsAndKeeps() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: hostKey)
    let kept = Recorder<[TailnetMac]>()
    let keys = Recorder<KeyHash>()
    let session = session { key, macs in
      keys.record(key)
      kept.record(macs)
    }
    let own = try mac("work", 1)
    let studio = try mac("studio", 2)
    let (ended, end) = AsyncStream<Closing>.makeStream()
    async let watching: Link?? = try? session.run(viewer, name: "work")
    async let shared: Void? = try? HostSession.run(
      host,
      capturing: .still,
      posting: .still,
      mayControl: false,
      pause: ManualClock.never,
      ended: ended,
      told: { _ in },
      routes: { [own.route] },
      tailnetMacs: { [own, studio] }
    )
    await eventually { kept.last != nil }
    #expect(kept.all == [[studio]])
    #expect(keys.all == [hostKey])
    end.finish()
    close()
    _ = await watching
    _ = await shared
  }

  @Test("a Mac viewer never asks for the tailnet's Macs, so Mac to Mac nothing new goes")
  func macNeverAsks() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("Home"), host: hostKey)
    let session = session(tailnetMacs: nil)
    async let watching: Link?? = try? session.run(viewer, name: "work")
    let heard = try await heard(on: host)
    #expect(!heard.contains(.tailnetWanted(TailnetWanted())))
    close()
    _ = await watching
  }

  // Reads the shared Mac's side of the control lane until the viewer's ask comes.
  private func asked(on host: Link) async throws {
    while try await host.control.receive() != .tailnetWanted(TailnetWanted()) {}
  }

  @Test("an iPhone viewer asks once, and takes only the first answer after its ask and the routes, however many come")
  func onlyFirstAnswer() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: hostKey)
    let kept = Recorder<[TailnetMac]>()
    let session = session { _, macs in kept.record(macs) }
    async let watching: Link?? = try? session.run(viewer, name: "work")
    let early = [try mac("early", 4)]
    let first = [try mac("studio", 2)]
    let later = [try mac("other", 3)]
    // Sent before the ask is read and before any routes: an answer the viewer never takes.
    try await host.control.send(.tailnetMacs(TailnetMacs(firstOf: early)))
    try await asked(on: host)
    try await host.control.send(.routes(Routes(firstOf: [try mac("work", 1).route])))
    try await host.control.send(.tailnetMacs(TailnetMacs(firstOf: first)))
    try await host.control.send(.tailnetMacs(TailnetMacs(firstOf: later)))
    let heard = try await heard(on: host)
    #expect(!heard.contains(.tailnetWanted(TailnetWanted())))
    #expect(kept.all == [first])
    close()
    _ = await watching
  }

  @Test("an answer before the routes, even after the ask, is not taken, so the shared Mac never lists itself")
  func notBeforeRoutes() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: hostKey)
    let kept = Recorder<[TailnetMac]>()
    let session = session { _, macs in kept.record(macs) }
    async let watching: Link?? = try? session.run(viewer, name: "work")
    let own = try mac("work", 1)
    let studio = try mac("studio", 2)
    try await asked(on: host)
    try await host.control.send(.tailnetMacs(TailnetMacs(firstOf: [own, studio])))
    try await host.control.send(.routes(Routes(firstOf: [own.route])))
    try await host.control.send(.tailnetMacs(TailnetMacs(firstOf: [own, studio])))
    _ = try await heard(on: host)
    #expect(kept.all == [[studio]])
    close()
    _ = await watching
  }
}
