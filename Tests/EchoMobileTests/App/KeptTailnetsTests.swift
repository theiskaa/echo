import EchoFront
import EchoLink
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoMobile

struct KeptTailnetsTests {
  private func mac(_ name: String, _ last: UInt8) throws -> TailnetMac {
    let route = try #require(TailnetRoute(.ipv4, bytes: [100, 64, 0, last]))
    return try #require(TailnetMac(name: name, route: route))
  }

  @Test("the newest list comes first, each address once, and no more than 24 in all")
  func newestFirstOnceEach() throws {
    var kept = KeptTailnets()
    let olderRange = 1...20
    let newerRange = 15...30
    let older = try olderRange.map { try mac("old-\($0)", UInt8($0)) }
    let newer = try newerRange.map { try mac("new-\($0)", UInt8($0)) }
    kept.heard(older, from: KeyHash.sample("Work"), at: Date(timeIntervalSinceReferenceDate: 0))
    kept.heard(newer, from: KeyHash.sample("Studio"), at: Date(timeIntervalSinceReferenceDate: 60))
    let names = kept.macs.map(\.name)
    #expect(names.count == 24)
    #expect(names.prefix(16) == ArraySlice(newerRange.map { "new-\($0)" }))
    #expect(Set(kept.macs.map(\.address)).count == 24)
  }

  @Test("a kept Mac whose address is outside Tailscale's ranges, or whose name no list could carry, is left out")
  func heldToTailscale() throws {
    let stored = """
      {"lists":{"a2V5":{"heard":0,"macs":[
        {"name":"isswork","address":"100.64.0.2"},
        {"name":"printer","address":"192.168.1.20"},
        {"name":"far","address":"8.8.8.8"},
        {"name":"bad name","address":"100.64.0.3"},
        {"name":"studio","address":"fd7a:115c:a1e0::5"}
      ]}}}
      """
    let decoder = JSONDecoder()
    let kept = try decoder.decode(KeptTailnets.self, from: Data(stored.utf8))
    #expect(kept.macs.map(\.name) == ["isswork", "studio"])
  }

  @Test("the log's line counts and says how old, never a name or an address")
  func lineHasNoNames() throws {
    var kept = KeptTailnets()
    #expect(kept.line(at: .now) == "none")
    kept.heard([try mac("isswork", 2)], from: KeyHash.sample("Work"), at: Date(timeIntervalSinceReferenceDate: 0))
    let line = kept.line(at: Date(timeIntervalSinceReferenceDate: 720))
    #expect(line == "1 from 1 Mac, the newest 12 min ago")
  }
}
