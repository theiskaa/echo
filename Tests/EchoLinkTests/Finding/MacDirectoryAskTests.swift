import EchoWire
import Foundation
import Testing

@testable import EchoLink

/// Every address one look asks in turn, and whether each spends the asks a look has for Macs that aren't paired.
struct MacDirectoryAskTests {
  private static let key = KeyHash(bytes: Data(repeating: 3, count: 32))

  private static func opened(_ name: String, at address: String) -> PairedMac {
    PairedMac(name: name, address: address, key: key, mayConnectHere: false)
  }

  private static func routed(_ name: String, at address: String, route: String) throws -> PairedMac {
    var mac = opened(name, at: address)
    mac.routes = [try #require(TailnetRoute.address(route))]
    return mac
  }

  // Each address asked in turn, as a look asks them, one at a time until none is left: "free" for a paired Mac's,
  // "spent" for one that spends an ask. Each is the first of those left to ask, and is free only for a paired Mac's.
  private static func asks(
    _ directory: MacDirectory,
    besides asked: Set<String> = [],
    othersLeft: Int = MacDirectory.othersAsked,
    tailnetHeard: Bool = true,
    networkHeard: Bool = true
  ) -> [String] {
    var asked = asked
    var spent = 0
    var asks: [String] = []
    while let ask = directory.nextAsk(
      besides: asked,
      othersLeft: othersLeft - spent,
      tailnetHeard: tailnetHeard,
      networkHeard: networkHeard
    ) {
      let first = directory.toAsk(
        besides: asked,
        othersLeft: othersLeft - spent,
        tailnetHeard: tailnetHeard,
        networkHeard: networkHeard
      )
      .first
      #expect(ask.address == first)
      #expect(ask.spends == !directory.asksPaired(ask.address))
      asked.insert(ask.address)
      if ask.spends {
        spent += 1
      }
      asks.append("\(ask.spends ? "spent" : "free") \(ask.address)")
    }
    #expect(
      directory.toAsk(
        besides: asked,
        othersLeft: othersLeft - spent,
        tailnetHeard: tailnetHeard,
        networkHeard: networkHeard
      ).isEmpty
    )
    return asks
  }

  @Test("paired Macs are asked free, then the others found, online before kept, each spending an ask till none is left")
  func pairedFreeOthersSpent() throws {
    let directory = MacDirectory(
      paired: [Self.opened("air", at: "air.local"), try Self.routed("studio", at: "studio.lan", route: "100.64.0.4")],
      onTailnet: [
        FoundMac(name: "kept", address: "kept.ts.net", online: nil),
        FoundMac(name: "work", address: "work.ts.net", online: true),
        FoundMac(name: "studio", address: "100.64.0.4", online: true),
        FoundMac(name: "phone", address: "phone.ts.net", online: false),
      ],
      onNetwork: [
        FoundMac(name: "air", address: "air.local", online: true),
        FoundMac(name: "mini", address: "mini.local", online: true),
      ]
    )
    #expect(
      Self.asks(directory) == [
        "free 100.64.0.4", "free air.local", "free studio.lan", "spent work.ts.net", "spent mini.local",
        "spent kept.ts.net",
      ]
    )
    #expect(
      Self.asks(directory, othersLeft: 1) == [
        "free 100.64.0.4", "free air.local", "free studio.lan", "spent work.ts.net",
      ]
    )
    #expect(Self.asks(directory, othersLeft: 0) == ["free 100.64.0.4", "free air.local", "free studio.lan"])
  }

  @Test("an address already asked is not asked again however it is written, an IPv4 one written as IPv6 too")
  func askedOnceHoweverWritten() throws {
    let directory = MacDirectory(
      paired: [try Self.routed("studio", at: "studio.local", route: "100.64.0.4")],
      onTailnet: [
        FoundMac(name: "far", address: "fd7a:115c:a1e0::5", online: true),
        FoundMac(name: "far", address: "fd7a:115c:a1e0:0:0:0:0:5", online: true),
        FoundMac(name: "desk", address: "100.64.0.6", online: true),
      ]
    )
    let asked: Set<String> = ["::ffff:100.64.0.4", "STUDIO.local", "fd7a:115c:a1e0:0::5"]
    #expect(Self.asks(directory, besides: asked) == ["spent 100.64.0.6"])
  }

  @Test("a list not heard yet in a look gives it nothing to ask, while the paired Macs are always asked")
  func onlyListsHeard() {
    let directory = MacDirectory(
      paired: [Self.opened("air", at: "air.local")],
      onTailnet: [FoundMac(name: "work", address: "work.ts.net", online: true)],
      onNetwork: [
        FoundMac(name: "air", address: "air.local", online: true),
        FoundMac(name: "mini", address: "mini.local", online: true),
      ]
    )
    #expect(Self.asks(directory, tailnetHeard: false, networkHeard: false) == ["free air.local"])
    #expect(Self.asks(directory, tailnetHeard: false) == ["free air.local", "spent mini.local"])
    #expect(Self.asks(directory, networkHeard: false) == ["free air.local", "spent work.ts.net"])
  }

  @Test(
    "whether an ask is free goes by how every list kept writes its addresses, so a route written otherwise spends one"
  )
  func freeByEveryListKept() throws {
    let directory = MacDirectory(
      paired: [try Self.routed("studio", at: "studio.local", route: "fd7a:115c:a1e0::4")],
      onTailnet: [FoundMac(name: "studio", address: "fd7a:115c:a1e0::4", online: true)]
    )
    #expect(Self.asks(directory) == ["free fd7a:115c:a1e0::4", "free studio.local"])
    #expect(
      Self.asks(directory, tailnetHeard: false) == ["free studio.local", "spent fd7a:115c:a1e0:0:0:0:0:4"]
    )
    #expect(
      Self.asks(directory, othersLeft: 0, tailnetHeard: false) == [
        "free studio.local", "spent fd7a:115c:a1e0:0:0:0:0:4",
      ]
    )
  }
}
