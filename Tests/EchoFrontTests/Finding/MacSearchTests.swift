import EchoLink
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoFront

@MainActor
struct MacSearchTests {
  private let key = KeyHash(bytes: Data(repeating: 1, count: 32))

  private func paired(_ addresses: [String]) -> [PairedMac] {
    addresses.enumerated()
      .map { index, address in
        PairedMac(
          name: address,
          address: address,
          key: KeyHash(bytes: Data(repeating: UInt8(index), count: 32)),
          mayConnectHere: true
        )
      }
  }

  private func search(
    tailnet: @escaping @Sendable () async -> [FoundMac] = { [] },
    nearby: @escaping @Sendable () async -> [FoundMac] = { [] },
    ask: @escaping MacSearch.Ask
  ) -> MacSearch {
    MacSearch(nearby: Nearby(macs: nearby), tailnet: Tailnet(macs: tailnet), ask: ask)
  }

  @Test("a look stopped gives way to the next, which starts afresh and ends as its own")
  func stopped() async throws {
    let (held, letGo) = AsyncStream<Void>.makeStream()
    let asked = Recorder<String>()
    let key = key
    let search = search { address, _, _ in
      asked.record(address)
      if address == "a" {
        for await _ in held {}
      }
      return .sharing(key)
    }
    search.paired(paired(["a"]))
    search.look(as: Identity.sample("home"))
    await eventually { asked.all == ["a"] }
    search.stop()
    #expect(!search.isLooking)
    search.look(as: Identity.sample("home"))
    #expect(search.isLooking)
    letGo.finish()
    await eventually { !search.isLooking }
    #expect(search.lastLook != nil)
    #expect(asked.all == ["a", "a"])
  }

  @Test("each answer shows as it comes")
  func answersAsTheyCome() async throws {
    let (slow, answer) = AsyncStream<Void>.makeStream()
    let key = key
    let search = search { address, _, _ in
      if address == "b" {
        for await _ in slow {}
      }
      return .sharing(key)
    }
    search.paired(paired(["a", "b"]))
    search.look(as: Identity.sample("home"))
    await eventually { search.directory.isSharing("a") == true }
    #expect(search.directory.isSharing("b") == nil)
    #expect(search.isLooking)
    answer.finish()
    await eventually { !search.isLooking }
    #expect(search.directory.isSharing("b") == true)
  }

  @Test("the paired Macs are asked at once, before the lists come")
  func pairedFirst() async throws {
    let (lists, come) = AsyncStream<Void>.makeStream()
    let asked = Recorder<String>()
    let search = search(
      tailnet: {
        for await _ in lists {}
        return []
      },
      ask: { address, _, _ in
        asked.record(address)
        return .noAnswer
      }
    )
    search.paired(paired(["a", "b"]))
    search.look(as: Identity.sample("home"))
    await eventually { asked.all.sorted() == ["a", "b"] }
    come.finish()
    await eventually { !search.isLooking }
  }

  @Test("a look under way is not started again")
  func oneLook() async throws {
    let (lists, come) = AsyncStream<Void>.makeStream()
    let looks = Recorder<Int>()
    let search = search(
      tailnet: {
        looks.record(1)
        for await _ in lists {}
        return []
      },
      ask: { _, _, _ in .noAnswer }
    )
    let identity = Identity.sample("home")
    search.look(as: identity)
    search.look(as: identity)
    come.finish()
    await eventually { !search.isLooking }
    #expect(looks.all.count == 1)
    search.look(as: identity)
    await eventually { !search.isLooking }
    #expect(looks.all.count == 2)
  }

  @Test("no more than four are asked at once")
  func fourAtOnce() async throws {
    let addresses = ["a", "b", "c", "d", "e", "f"]
    let gates = Dictionary(uniqueKeysWithValues: addresses.map { ($0, AsyncStream<Void>.makeStream()) })
    let asked = Recorder<String>()
    let search = search { address, _, _ in
      asked.record(address)
      if let gate = gates[address] {
        for await _ in gate.stream {}
      }
      return .noAnswer
    }
    search.paired(paired(addresses))
    search.look(as: Identity.sample("home"))
    await eventually { asked.all.count == 4 }
    await settle()
    #expect(asked.all.count == 4)
    gates[asked.all[0]]?.continuation.finish()
    await eventually { asked.all.count == 5 }
    for gate in gates.values {
      gate.continuation.finish()
    }
    await eventually { !search.isLooking }
    #expect(asked.all.sorted() == addresses)
  }

  @Test("answers from addresses no longer asked are forgotten")
  func forgetsAnswers() async throws {
    let key = key
    let search = search { _, _, _ in .sharing(key) }
    let identity = Identity.sample("home")
    search.paired(paired(["old"]))
    search.look(as: identity)
    await eventually { !search.isLooking }
    #expect(search.directory.isSharing("old") == true)
    search.paired([])
    search.look(as: identity)
    await eventually { !search.isLooking }
    #expect(search.directory.isSharing("old") == nil)
  }

  @Test("a route is asked with its Mac's key")
  func routeKeyed() async throws {
    let asked = Recorder<(address: String, expecting: KeyHash?)>()
    let search = search { address, _, expecting in
      asked.record((address, expecting))
      return .noAnswer
    }
    var macs = paired(["air.local"])
    macs[0].routes = [try #require(TailnetRoute(.ipv4, bytes: [100, 101, 102, 103]))]
    search.paired(macs)
    search.look(as: Identity.sample("home"))
    await eventually { !search.isLooking }
    let keys = Dictionary(uniqueKeysWithValues: asked.all.map { ($0.address, $0.expecting) })
    #expect(keys == ["air.local": nil, "100.101.102.103": macs[0].key])
  }

  @Test("a paired Mac's route answering with another key is listed as another key, not as not sharing")
  func routeOtherKey() async throws {
    let address = "100.101.102.103"
    let search = search(
      tailnet: { [FoundMac(name: "air", address: address, online: true)] },
      ask: { _, _, expecting in expecting == nil ? .noAnswer : .otherKey }
    )
    var macs = paired([address])
    macs[0].routes = [try #require(TailnetRoute(.ipv4, bytes: [100, 101, 102, 103]))]
    search.paired(macs)
    search.look(as: Identity.sample("home"))
    await eventually { !search.isLooking }
    let listed = try #require(search.directory.listed.first)
    #expect(listed.otherKey)
    #expect(listed.address == address)
  }
}
