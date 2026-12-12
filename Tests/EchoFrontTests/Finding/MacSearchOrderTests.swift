import EchoLink
import EchoTestSupport
import Foundation
import Testing

@testable import EchoFront

/// Which Macs a look asks, in what order, and how its probes share four places with every other look's.
@MainActor
struct MacSearchOrderTests {
  private func found(_ prefix: String, _ count: Int, online: Bool?) -> [FoundMac] {
    let numbers = 0..<count
    return numbers.map { FoundMac(name: "\(prefix)\($0)", address: "\(prefix)\($0)", online: online) }
  }

  @Test("a look asks at most so many Macs that aren't paired, its lists heard one after the other together")
  func oneLimitPerLook() async throws {
    let (held, letGo) = AsyncStream<Void>.makeStream()
    let network = found("n", 20, online: true)
    let tailnet = found("t", 20, online: true)
    let asked = Recorder<String>()
    let search = MacSearch(
      nearby: Nearby { network },
      tailnet: Tailnet {
        for await _ in held {}
        return tailnet
      },
      ask: { address, _, _ in
        asked.record(address)
        return .noAnswer
      }
    )
    search.look(as: Identity.sample("home"))
    await eventually { asked.all.count == 20 }
    letGo.finish()
    await eventually { !search.isLooking }
    #expect(asked.all.count == MacDirectory.othersAsked)
  }

  @Test("a Mac heard on this network is asked before Macs only kept from a list, though the list came first")
  func heardBeforeKept() async throws {
    let held = HeldProbes()
    let (network, letNetworkGo) = AsyncStream<Void>.makeStream()
    let kept = found("k", 6, online: nil)
    let desk = FoundMac(name: "desk", address: "desk.local", online: true)
    let search = MacSearch(
      nearby: Nearby {
        for await _ in network {}
        return [desk]
      },
      tailnet: Tailnet { kept },
      ask: { address, _, _ in await held.ask(address) }
    )
    search.look(as: Identity.sample("home"))
    await eventually { held.asked.all.count == 4 }
    letNetworkGo.finish()
    await settle()
    held.letGo("k0")
    await eventually { held.asked.all.count == 5 }
    #expect(held.asked.all.last == "desk.local")
    held.letAllGo()
    await eventually { !search.isLooking }
  }

  @Test("a look started while a stopped one's probes still run shares the same four places with them")
  func fourAcrossLooks() async throws {
    let held = HeldProbes()
    let listed = found("t", 6, online: true)
    let search = MacSearch(
      nearby: Nearby { [] },
      tailnet: Tailnet { listed },
      ask: { address, _, _ in await held.ask(address) }
    )
    search.look(as: Identity.sample("home"))
    await eventually { held.asked.all.count == 4 }
    search.stop()
    search.look(as: Identity.sample("home"))
    await settle()
    #expect(held.asked.all.count == 4)
    held.letGo("t0")
    await eventually { held.asked.all.count > 4 }
    held.letAllGo()
    await eventually { !search.isLooking }
    #expect(held.most == 4)
  }

  @Test("a look stopped before it started asks nothing at all, not even for a list")
  func stoppedBeforeStart() async throws {
    let reads = Recorder<String>()
    let search = MacSearch(
      nearby: Nearby {
        reads.record("network")
        return []
      },
      tailnet: Tailnet {
        reads.record("tailnet")
        return []
      },
      ask: { address, _, _ in
        reads.record(address)
        return .noAnswer
      }
    )
    search.paired([PairedMac(name: "a", address: "a.local", key: KeyHash.sample("a"), mayConnectHere: true)])
    search.look(as: Identity.sample("home"))
    search.stop()
    await settle()
    #expect(reads.all.isEmpty)
  }
}
