import EchoLink
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoViewer

/// A viewer once let in, against the shared Mac's side of the link read by hand.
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

  // What the viewer sends on the control lane until it has answered two clock probes of the shared Mac's, one after
  // the other: by then whatever it sends by itself as it is let in has gone.
  private func heard(on host: Link) async throws -> [ControlMessage] {
    var heard: [ControlMessage] = []
    for id: UInt32 in [9, 10] {
      try await host.control.send(.clockProbe(ClockProbe(id: id, sent: 1)))
      while true {
        let message = try await host.control.receive()
        if case .clockReply(let reply) = message, reply.id == id {
          break
        }
        heard.append(message)
      }
    }
    return heard
  }

  @Test("an iPhone viewer asks once let in, hears the tailnet's Macs and keeps them under the shared Mac's key")
  func iPhoneHearsAndKeeps() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("iPhone"), host: hostKey)
    let kept = Recorder<[TailnetMac]>()
    let keys = Recorder<KeyHash>()
    let session = session { key, macs in
      keys.record(key)
      kept.record(macs)
    }
    async let watching: Link?? = try? session.run(viewer, name: "work")
    let heard = try await heard(on: host)
    #expect(heard.filter { $0 == .tailnetWanted(TailnetWanted()) }.count == 1)
    let route = try #require(TailnetRoute(.ipv4, bytes: [100, 64, 0, 2]))
    let macs = [try #require(TailnetMac(name: "isswork", route: route))]
    try await host.control.send(.tailnetMacs(TailnetMacs(firstOf: macs)))
    await eventually { kept.last == macs }
    #expect(keys.all == [hostKey])
    close()
    _ = await watching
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
}
