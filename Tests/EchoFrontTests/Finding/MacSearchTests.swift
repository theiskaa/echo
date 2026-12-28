import EchoLink
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoFront

@MainActor
@Suite(.timeLimit(.minutes(1)))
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

  @Test("Local Network is off once a Mac asked says so, before the browse it holds ends, until a browse gets under way")
  func localNetworkOff() async throws {
    let (held, letGo) = AsyncStream<Void>.makeStream()
    let isOff = Mutex(true)
    let search = MacSearch(
      nearby: Nearby {
        for await _ in held {}
        return NearbyLook(macs: [], browse: isOff.withLock(\.self) ? .held : .underWay(after: .zero))
      },
      tailnet: Tailnet(macs: { [] }),
      ask: { _, _, _ in isOff.withLock(\.self) ? .localNetworkRefused : .noAnswer }
    )
    search.paired(paired(["a"]))
    search.look(as: Identity.sample("home"))
    await untilObserved { search.localNetworkOff }
    #expect(search.isLooking)
    letGo.finish()
    await untilObserved { !search.isLooking }
    #expect(search.localNetworkOff)
    isOff.withLock { $0 = false }
    search.look(as: Identity.sample("home"))
    await untilObserved { !search.isLooking }
    #expect(!search.localNetworkOff)
  }

  @Test(
    "a browse Local Network holds says it is off with no Mac to ask, on a launch's first look and later",
    arguments: [NearbyLook.Browse.held, .refused]
  )
  func localNetworkHoldsBrowse(browse: NearbyLook.Browse) async throws {
    let nearby = Nearby { NearbyLook(macs: [], browse: browse) }
    let search = MacSearch(nearby: nearby, tailnet: Tailnet(macs: { [] }), ask: { _, _, _ in .noAnswer })
    search.look(as: Identity.sample("home"))
    await untilObserved { !search.isLooking }
    #expect(search.localNetworkOff)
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
    gates[try #require(asked.all.first)]?.continuation.finish()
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

  @Test("a route is asked with its Mac's key, and a Mac opened there answering with another key is listed so")
  func routeKeyed() async throws {
    let asked = Recorder<(address: String, expecting: KeyHash?)>()
    let search = search(
      tailnet: { [FoundMac(name: "air", address: "100.101.102.103", online: true)] },
      ask: { address, _, expecting in
        asked.record((address, expecting))
        return address == "100.101.102.103" ? .otherKey : .noAnswer
      }
    )
    var macs = paired(["air.local", "100.101.102.103"])
    macs[0].routes = [try #require(TailnetRoute(.ipv4, bytes: [100, 101, 102, 104]))]
    macs[1].routes = [try #require(TailnetRoute(.ipv4, bytes: [100, 101, 102, 103]))]
    search.paired(macs)
    search.look(as: Identity.sample("home"))
    await eventually { !search.isLooking }
    let keys = Dictionary(uniqueKeysWithValues: asked.all.map { ($0.address, $0.expecting) })
    #expect(keys == ["air.local": nil, "100.101.102.104": macs[0].key, "100.101.102.103": macs[1].key])
    #expect(search.directory.listed.map(\.otherKey) == [false, true])
  }
}
