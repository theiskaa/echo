import EchoWire
import Foundation
import Testing

@testable import EchoLink

/// Macs only kept from a list another Mac handed over, which may be long gone, beside those found now.
struct MacDirectoryKeptTests {
  private static let key = KeyHash(bytes: Data(repeating: 3, count: 32))
  private static let other = KeyHash(bytes: Data(repeating: 4, count: 32))

  private static func kept(_ name: String, at address: String) -> FoundMac {
    FoundMac(name: name, address: address, online: nil)
  }

  @Test("two tailnet addresses are two Macs, never one taken for the other by their first part")
  func addressesWhole() {
    #expect(MacDirectory.host("100.64.0.1") == "100.64.0.1")
    #expect(MacDirectory.host("FD7A:115C:A1E0::1") == "fd7a:115c:a1e0::1")
    #expect(MacDirectory.host("Work.local") == "work")
    let paired = PairedMac(name: "Studio", address: "100.64.0.1", key: Self.key, mayConnectHere: false)
    let directory = MacDirectory(
      paired: [paired],
      onTailnet: [FoundMac(name: "desk", address: "100.64.0.2", online: true)]
    )
    #expect(directory.listed.first?.address == "100.64.0.1")
    #expect(directory.opening("100.64.0.2").expecting == nil)
  }

  @Test("a full kept list never crowds out a Mac heard on this network now")
  func keptLast() {
    let numbers = 0..<MacDirectory.othersAsked
    let kept = numbers.map { Self.kept("kept\($0)", at: "100.64.1.\($0)") }
    let heard = FoundMac(name: "desk", address: "desk.local", online: true)
    let directory = MacDirectory(onTailnet: kept, onNetwork: [heard])
    let asking = directory.toAsk()
    #expect(asking.first == "desk.local")
    #expect(asking.count == MacDirectory.othersAsked)
  }

  @Test("a paired Mac only kept on a list, not answering, reads as out of reach and can still be opened")
  func keptNeverOnline() {
    let paired = PairedMac(name: "Studio", address: "studio.local", key: Self.key, mayConnectHere: false)
    var directory = MacDirectory(paired: [paired], onTailnet: [Self.kept("studio", at: "100.64.0.2")])
    directory.answered("studio.local", with: nil)
    directory.answered("100.64.0.2", with: nil)
    let row = directory.listed.first
    #expect(row?.online == nil)
    #expect(row?.sharing == false)
    #expect(row?.address == "studio.local")
  }

  @Test("a paired Mac at a kept tailnet address gone dead is listed where it answered with its key, and opened there")
  func verifiedWins() throws {
    let paired = PairedMac(name: "Studio", address: "100.64.0.2", key: Self.key, mayConnectHere: false)
    var directory = MacDirectory(
      paired: [paired],
      onTailnet: [Self.kept("studio", at: "100.64.0.2")],
      onNetwork: [FoundMac(name: "desk", address: "desk.local", online: true)]
    )
    directory.answered("100.64.0.2", with: nil)
    directory.answered("desk.local", with: Self.key)
    #expect(directory.listed.map(\.address) == ["desk.local"])
    #expect(directory.listed.first?.sharing == true)
    #expect(directory.opening("desk.local").expecting == Self.key)
    let route = try #require(TailnetRoute.address("100.64.0.2"))
    let tried = ReachOrder.addresses(asked: "desk.local", kept: paired.address, routes: [route])
    #expect(tried == ["desk.local", "100.64.0.2"])
  }

  @Test("a paired Mac that answered where it was opened is listed there, sharing, though its advert's address failed")
  func savedVerifiedWins() {
    let paired = PairedMac(name: "desk", address: "desk.tail.ts.net", key: Self.key, mayConnectHere: false)
    var directory = MacDirectory(
      paired: [paired],
      onNetwork: [FoundMac(name: "desk", address: "desk.local", online: true)]
    )
    directory.answered("desk.tail.ts.net", with: Self.key)
    directory.answered("desk.local", with: nil)
    #expect(directory.listed.map(\.address) == ["desk.tail.ts.net"])
    #expect(directory.listed.first?.sharing == true)
    let asking = directory.toAsk()
    #expect(asking.contains("desk.tail.ts.net"))
  }

  @Test("a paired Mac that answered where it was opened is online and opens, whatever a list's Mac of its name says")
  func verifiedOnline() {
    let paired = PairedMac(name: "desk", address: "desk.local", key: Self.key, mayConnectHere: false)
    var directory = MacDirectory(
      paired: [paired],
      onTailnet: [FoundMac(name: "desk", address: "100.64.0.9", online: false)]
    )
    directory.answered("desk.local", with: Self.key)
    #expect(directory.listed.map(\.address) == ["desk.local"])
    #expect(directory.listed.first?.online == true)
    #expect(directory.listed.first?.sharing == true)
  }

  @Test("every route of a paired Mac expects its key, however written, and one address written two ways is asked once")
  func everyRoutePinned() throws {
    var paired = PairedMac(name: "Studio", address: "studio.local", key: Self.key, mayConnectHere: false)
    paired.routes = [
      try #require(TailnetRoute(.name, bytes: Array("studio.example.ts.net".utf8))),
      try #require(TailnetRoute.address("100.64.0.4")),
      try #require(TailnetRoute.address("fd7a:115c:a1e0::4")),
    ]
    let directory = MacDirectory(
      paired: [paired],
      onTailnet: [
        FoundMac(name: "far", address: "fd7a:115c:a1e0::5", online: true),
        FoundMac(name: "far", address: "fd7a:115c:a1e0:0:0:0:0:5", online: true),
      ]
    )
    #expect(directory.expecting(at: "studio.example.ts.net") == Self.key)
    #expect(directory.expecting(at: "fd7a:115c:a1e0:0:0:0:0:4") == Self.key)
    #expect(directory.expecting(at: "::ffff:100.64.0.4") == Self.key)
    #expect(directory.toAsk() == ["studio.local", "100.64.0.4", "fd7a:115c:a1e0::5"])
  }

  @Test("a kept address that answers with the paired Mac's key is where the paired Mac is")
  func keptAnswering() {
    let paired = PairedMac(name: "Studio", address: "studio.local", key: Self.key, mayConnectHere: false)
    var directory = MacDirectory(paired: [paired], onTailnet: [Self.kept("studio", at: "100.64.0.2")])
    directory.answered("studio.local", with: nil)
    directory.answered("100.64.0.2", with: Self.key)
    #expect(directory.listed.first?.address == "100.64.0.2")
    #expect(directory.listed.first?.sharing == true)
  }

  @Test("a kept address that doesn't answer never hides the same Mac found on this network")
  func keptNeverShadows() {
    let directory = MacDirectory(
      onTailnet: [Self.kept("desk", at: "desk.tail1234.ts.net")],
      onNetwork: [FoundMac(name: "desk", address: "desk.local", online: true)]
    )
    #expect(directory.found.map(\.address) == ["desk.local"])
  }
}
