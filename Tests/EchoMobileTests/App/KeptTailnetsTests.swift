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
    let olderRange = 5...30
    let newerRange = 1...10
    let older = try olderRange.map { try mac("old-\($0)", UInt8($0)) }
    let newer = try newerRange.map { try mac("new-\($0)", UInt8($0)) }
    kept.heard(older, from: KeyHash.sample("Work"), at: Date(timeIntervalSinceReferenceDate: 0))
    kept.heard(newer, from: KeyHash.sample("Studio"), at: Date(timeIntervalSinceReferenceDate: 60))
    let macs = kept.macs(at: Date(timeIntervalSinceReferenceDate: 120))
    let names = macs.map(\.name)
    #expect(names.count == 24)
    // The older list's 5 to 10 are the newer one's addresses, so they are left out right after the newer list.
    #expect(names.prefix(11) == ArraySlice(newerRange.map { "new-\($0)" } + ["old-11"]))
    #expect(Set(macs.map(\.address)).count == 24)
  }

  @Test("a list is asked for two weeks after it came, then no more, and the log counts only those asked")
  func twoWeeks() throws {
    var kept = KeptTailnets()
    let day: TimeInterval = 24 * 60 * 60
    let came = Date(timeIntervalSinceReferenceDate: 0)
    kept.heard([try mac("isswork", 2)], from: KeyHash.sample("Work"), at: came)
    let later = kept.macs(at: came.addingTimeInterval(13 * day))
    #expect(later.map(\.name) == ["isswork"])
    #expect(kept.macs(at: came.addingTimeInterval(14 * day)).isEmpty)
    #expect(kept.line(at: came.addingTimeInterval(14 * day)) == "none")
  }

  @Test("a kept Mac never says it is online, as its list may be days old")
  func neverOnline() throws {
    var kept = KeptTailnets()
    kept.heard([try mac("isswork", 2)], from: KeyHash.sample("Work"), at: .now)
    let macs = kept.macs(at: .now)
    #expect(macs.map(\.online) == [nil])
  }

  @Test("a kept Mac outside Tailscale's ranges, in its 4via6 range, or with a name no list could carry, is left out")
  func heldToTailscale() throws {
    let stored = """
      {"lists":{"a2V5":{"heard":0,"macs":[
        {"name":"isswork","address":"100.64.0.2"},
        {"name":"printer","address":"192.168.1.20"},
        {"name":"far","address":"8.8.8.8"},
        {"name":"bad name","address":"100.64.0.3"},
        {"name":"studio","address":"fd7a:115c:a1e0::5"},
        {"name":"behind","address":"fd7a:115c:a1e0:b1a:0:1:c0a8:105"}
      ]}}}
      """
    let decoder = JSONDecoder()
    let kept = try decoder.decode(KeptTailnets.self, from: Data(stored.utf8))
    let macs = kept.macs(at: Date(timeIntervalSinceReferenceDate: 0))
    #expect(macs.map(\.name) == ["isswork", "studio"])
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
