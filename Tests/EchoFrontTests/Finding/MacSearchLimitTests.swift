import EchoLink
import EchoTestSupport
import Foundation
import Synchronization
import Testing

@testable import EchoFront

/// How many a look asks at once, which list it asks first, and what a look stopped still does.
@MainActor
struct MacSearchLimitTests {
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

  private func found(_ addresses: [String]) -> [FoundMac] {
    addresses.map { FoundMac(name: $0, address: $0, online: true) }
  }

  @Test("no more than four are asked at once in all, the paired Macs and the Macs on a list together")
  func fourInAll() async throws {
    let addresses = ["a", "b", "c", "d", "e", "f"]
    let gates = Dictionary(uniqueKeysWithValues: addresses.map { ($0, AsyncStream<Void>.makeStream()) })
    let asked = Recorder<String>()
    let listed = found(["d", "e", "f"])
    let search = MacSearch(
      nearby: Nearby { [] },
      tailnet: Tailnet { listed },
      ask: { address, _, _ in
        asked.record(address)
        if let gate = gates[address] {
          for await _ in gate.stream {}
        }
        return .noAnswer
      }
    )
    search.paired(paired(["a", "b", "c"]))
    search.look(as: Identity.sample("home"))
    await eventually { asked.all.count == 4 }
    await settle()
    #expect(asked.all.count == 4)
    gates[try #require(asked.all.first)]?.continuation.finish()
    await eventually { asked.all.count == 5 }
    await settle()
    #expect(asked.all.count == 5)
    for gate in gates.values {
      gate.continuation.finish()
    }
    await eventually { !search.isLooking }
    #expect(asked.all.sorted() == addresses)
  }

  @Test("a Mac heard on this network is asked as its list comes, while the tailnet's list is still awaited")
  func networkNotHeldBack() async throws {
    let (held, letGo) = AsyncStream<Void>.makeStream()
    let asked = Recorder<String>()
    let heard = found(["desk.local"])
    let search = MacSearch(
      nearby: Nearby { heard },
      tailnet: Tailnet {
        for await _ in held {}
        return []
      },
      ask: { address, _, _ in
        asked.record(address)
        return .noAnswer
      }
    )
    search.look(as: Identity.sample("home"))
    await eventually { asked.all == ["desk.local"] }
    letGo.finish()
    await eventually { !search.isLooking }
  }

  @Test("a look stopped changes nothing it hears after, so the look after it keeps its own answers")
  func stoppedHearsNothing() async throws {
    let (held, letGo) = AsyncStream<Void>.makeStream()
    let asks = Recorder<String>()
    let key = key
    let search = MacSearch(
      nearby: Nearby { [] },
      tailnet: Tailnet { [] },
      ask: { address, _, _ in
        asks.record(address)
        // The first look's ask answers late, as sharing, even once its look is stopped, as a handshake under way may;
        // the next look's at once, as nothing there.
        guard asks.all.count == 1 else {
          return .noAnswer
        }
        // Unstructured: stopping the look doesn't end the wait.
        await Task {
          for await _ in held {}
        }
        .value
        return .sharing(key)
      }
    )
    search.paired(paired(["a"]))
    search.look(as: Identity.sample("home"))
    await eventually { asks.all.count == 1 }
    search.stop()
    search.look(as: Identity.sample("home"))
    await eventually { !search.isLooking }
    #expect(search.directory.isSharing("a") == false)
    letGo.finish()
    await settle()
    #expect(search.directory.isSharing("a") == false)
    #expect(asks.all == ["a", "a"])
  }

  @Test("a look asked for again while one is under way runs once more as it ends, so a list changed under it is read")
  func againAfter() async throws {
    let (held, letGo) = AsyncStream<Void>.makeStream()
    let reads = Recorder<Int>()
    let search = MacSearch(
      nearby: Nearby { [] },
      tailnet: Tailnet {
        reads.record(1)
        if reads.all.count == 1 {
          for await _ in held {}
        }
        return []
      },
      ask: { _, _, _ in .noAnswer }
    )
    search.look(as: Identity.sample("home"))
    await eventually { reads.all.count == 1 }
    search.lookAgain(as: Identity.sample("home"))
    letGo.finish()
    await eventually { reads.all.count == 2 }
    await eventually { !search.isLooking }
  }

  @Test("the tailnet's Macs let go during a look are not brought back by the list it read before")
  func letGoStaysGone() async throws {
    let (held, letGo) = AsyncStream<Void>.makeStream()
    let listed = found(["100.64.0.2", "100.64.0.3"])
    let search = MacSearch(
      nearby: Nearby { [] },
      tailnet: Tailnet {
        for await _ in held {}
        return listed
      },
      ask: { _, _, _ in .noAnswer }
    )
    search.look(as: Identity.sample("home"))
    search.keepOnTailnet([listed[1]])
    letGo.finish()
    await eventually { !search.isLooking }
    #expect(search.directory.onTailnet.map(\.address) == ["100.64.0.3"])
  }

  @Test("the paired Macs a look asks never spend the asks its lists' Macs get, before this network's browse or after")
  func pairedSpendNothing() async throws {
    let (network, letNetworkGo) = AsyncStream<Void>.makeStream()
    let asked = Recorder<String>()
    let numbers = 0..<MacDirectory.othersAsked
    let listed = numbers.map { FoundMac(name: "t\($0)", address: "t\($0)", online: true) }
    let search = MacSearch(
      nearby: Nearby {
        for await _ in network {}
        return []
      },
      tailnet: Tailnet { listed },
      ask: { address, _, _ in
        asked.record(address)
        return .noAnswer
      }
    )
    search.paired(paired(["a", "b", "c"]))
    search.look(as: Identity.sample("home"))
    await eventually { asked.all.count == 3 + MacDirectory.othersAsked / 2 }
    await settle()
    #expect(asked.all.count == 3 + MacDirectory.othersAsked / 2)
    let pairedAsked: Set = ["a", "b", "c"]
    #expect(pairedAsked.isSubset(of: asked.all))
    letNetworkGo.finish()
    await eventually { !search.isLooking }
    #expect(asked.all.count == 3 + MacDirectory.othersAsked)
  }

  @Test("an address waiting for a place to be asked from builds the paired Macs' addresses once, however many are kept")
  func waitingBuildsOnce() async throws {
    let (tailnetHeld, letTailnetGo) = AsyncStream<Void>.makeStream()
    let (networkHeld, letNetworkGo) = AsyncStream<Void>.makeStream()
    let (askHeld, letAsksGo) = AsyncStream<Void>.makeStream()
    let holding = Mutex(false)
    let asked = Recorder<String>()
    let numbers = 0..<100
    let listed = numbers.map { FoundMac(name: "t\($0)", address: "t\($0)", online: true) }
    let search = MacSearch(
      nearby: Nearby {
        if holding.withLock({ $0 }) {
          for await _ in networkHeld {}
        }
        return []
      },
      tailnet: Tailnet {
        if holding.withLock({ $0 }) {
          for await _ in tailnetHeld {}
        }
        return listed
      },
      ask: { address, _, _ in
        guard holding.withLock({ $0 }) else {
          return .noAnswer
        }
        asked.record(address)
        for await _ in askHeld {}
        return .noAnswer
      }
    )
    search.paired(paired(["a", "b", "c", "d", "e"]))
    search.look(as: Identity.sample("home"))
    await eventually { !search.isLooking }
    #expect(search.directory.onTailnet.count == listed.count)
    holding.withLock { $0 = true }
    let built = PairedAsksBuilt()
    PairedAsksBuilt.$counting.withValue(built) {
      search.look(as: Identity.sample("home"))
    }
    await eventually { asked.all.count == 4 }
    await settle()
    #expect(asked.all.count == 4)
    // Each of the four asked builds them to be chosen and again to be told whether it spends; the fifth, waiting, only
    // to be chosen.
    #expect(built.built == 4 * 2 + 1)
    letAsksGo.finish()
    letTailnetGo.finish()
    letNetworkGo.finish()
    await eventually { !search.isLooking }
  }
}
