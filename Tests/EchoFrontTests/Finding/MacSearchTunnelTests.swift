import EchoLink
import EchoTestSupport
import Foundation
import Testing

@testable import EchoFront

/// What a look asks over the tailnet: only with a tunnel up, only from its own list, and nothing let go of.
@MainActor
struct MacSearchTunnelTests {
  @Test("with no tunnel up, no tailnet address is asked, a paired Mac's included, nor is the tailnet's list read")
  func noTunnel() async throws {
    let up = Recorder<Bool>()
    let reads = Recorder<Int>()
    let asked = Recorder<String>()
    let listed = [FoundMac(name: "desk", address: "100.64.0.2", online: true)]
    let search = MacSearch(
      nearby: Nearby { [FoundMac(name: "mini", address: "mini.local", online: true)] },
      tailnet: Tailnet {
        reads.record(1)
        return listed
      },
      tunnel: { up.last ?? false },
      ask: { address, _, _ in
        asked.record(address)
        return .noAnswer
      }
    )
    search.paired([PairedMac(name: "work", address: "100.64.0.9", key: KeyHash.sample("work"), mayConnectHere: true)])
    up.record(true)
    search.look(as: Identity.sample("home"))
    await eventually { !search.isLooking }
    #expect(Set(asked.all) == ["100.64.0.9", "100.64.0.2", "mini.local"])
    #expect(search.hasTunnel)
    up.record(false)
    search.look(as: Identity.sample("home"))
    await eventually { !search.isLooking }
    #expect(reads.all.count == 1)
    #expect(asked.all.count == 4)
    #expect(asked.last == "mini.local")
    #expect(search.lastLook?.line.contains("Tailscale off") == true)
    #expect(!search.hasTunnel)
  }

  @Test("the tailnet's Macs a look before found aren't asked until this look's own list came, nor if it lacks them")
  func onlyItsOwnList() async throws {
    let lists = Recorder<Int>()
    let (held, letGo) = AsyncStream<Void>.makeStream()
    let asked = Recorder<String>()
    let search = MacSearch(
      nearby: Nearby { [FoundMac(name: "mini", address: "mini.local", online: true)] },
      tailnet: Tailnet {
        lists.record(1)
        guard lists.all.count > 1 else {
          return [FoundMac(name: "desk", address: "100.64.0.2", online: true)]
        }
        for await _ in held {}
        return []
      },
      ask: { address, _, _ in
        asked.record(address)
        return .noAnswer
      }
    )
    search.look(as: Identity.sample("home"))
    await eventually { !search.isLooking }
    #expect(asked.all.filter { $0 == "100.64.0.2" }.count == 1)
    search.look(as: Identity.sample("home"))
    await eventually { asked.all.filter { $0 == "mini.local" }.count == 2 }
    await settle()
    letGo.finish()
    await eventually { !search.isLooking }
    #expect(asked.all.filter { $0 == "100.64.0.2" }.count == 1)
  }

  @Test("the tailnet's Macs let go of during a look are never asked in it, though they were waiting their turn")
  func letGoNeverAsked() async throws {
    let held = HeldProbes()
    let numbers = 2..<8
    let listed = numbers.map { FoundMac(name: "m\($0)", address: "100.64.0.\($0)", online: true) }
    let search = MacSearch(
      nearby: Nearby { [] },
      tailnet: Tailnet { listed },
      ask: { address, _, _ in await held.ask(address) }
    )
    search.look(as: Identity.sample("home"))
    await eventually { held.asked.all.count == 4 }
    search.keepOnTailnet([])
    held.letAllGo()
    await eventually { !search.isLooking }
    #expect(held.asked.all.count == 4)
  }

  @Test("a tailnet Mac still kept takes the name its kept list gives it, at once")
  func keptName() async {
    let search = MacSearch(
      nearby: Nearby { [] },
      tailnet: Tailnet { [FoundMac(name: "desk", address: "100.64.0.2", online: nil)] },
      ask: { _, _, _ in .noAnswer }
    )
    search.look(as: Identity.sample("home"))
    await eventually { !search.isLooking }
    search.keepOnTailnet([FoundMac(name: "studio", address: "100.64.0.2", online: nil)])
    #expect(search.directory.onTailnet.map(\.name) == ["studio"])
  }
}
