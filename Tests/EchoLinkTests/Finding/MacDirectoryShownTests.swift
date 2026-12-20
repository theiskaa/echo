import EchoWire
import Foundation
import Testing

@testable import EchoLink

struct MacDirectoryShownTests {
  private let studioKey = KeyHash(bytes: Data(repeating: 5, count: 32))

  private var studio: PairedMac {
    PairedMac(name: "Studio", address: "studio.example.ts.net", key: studioKey, mayConnectHere: false)
  }

  @Test("a Mac found by its name alone, whose key hasn't answered, is never said to be where it was found")
  func unverified() {
    let found = FoundMac(name: "Studio", address: "studio.local", online: true)
    let directory = MacDirectory(paired: [studio], onNetwork: [found])
    #expect(directory.listed.first?.address == "studio.local")
    #expect(directory.shownAddress(of: studio) == "studio.example.ts.net")
  }

  @Test("a Mac whose key answered at another address it was found at is said to be there")
  func verified() {
    let found = FoundMac(name: "Studio", address: "studio.local", online: true)
    var directory = MacDirectory(paired: [studio], onNetwork: [found])
    directory.answered("studio.local", with: studioKey)
    #expect(directory.shownAddress(of: studio) == "studio.local")
  }

  @Test("another Mac's key at an address found by the same name never moves where the Mac is said to be")
  func otherKey() {
    let found = FoundMac(name: "Studio", address: "studio.local", online: true)
    var directory = MacDirectory(paired: [studio], onNetwork: [found])
    directory.answered("studio.local", with: KeyHash(bytes: Data(repeating: 6, count: 32)))
    #expect(directory.shownAddress(of: studio) == "studio.example.ts.net")
  }

  @Test("a route the Mac told, answering alone or found on the tailnet, is never said: where it was opened is")
  func route() throws {
    var mac = studio
    mac.address = "studio.local"
    mac.routes = [
      try #require(TailnetRoute(.ipv4, bytes: [100, 101, 102, 103])),
      try #require(TailnetRoute(.name, bytes: Array("studio.tail1.ts.net".utf8))),
    ]
    let found = FoundMac(name: "Studio", address: "studio.tail1.ts.net", online: true)
    var directory = MacDirectory(paired: [mac], onTailnet: [found])
    directory.answered("100.101.102.103", with: studioKey)
    directory.answered("studio.tail1.ts.net", with: studioKey)
    #expect(directory.listed.first?.address != "studio.local")
    #expect(directory.shownAddress(of: mac) == "studio.local")
  }

  @Test("a Mac this one doesn't open is said to be nowhere")
  func notOpened() {
    var mac = studio
    mac.address = nil
    let directory = MacDirectory(paired: [mac])
    #expect(directory.shownAddress(of: mac) == nil)
  }

  @Test("a paired Mac is listed with the kind it said it is, found or not, and one only found with none")
  func kind() throws {
    var named = studio
    named.device = .mac
    let found = FoundMac(name: "Other", address: "other.local", online: true)
    var directory = MacDirectory(paired: [named], onNetwork: [found])
    directory.answered("other.local", with: KeyHash(bytes: Data(repeating: 6, count: 32)))
    #expect(directory.listed.first { $0.pairedKey == studioKey }?.device == .mac)
    #expect(try #require(directory.listed.first { $0.pairedKey == nil }).device == nil)
  }

  @Test("a Mac remembered as one that connects here, found sharing under its key, is listed as the kind it said it is")
  func foundKind() throws {
    var remembered = PairedMac(name: "Studio's iPad", address: nil, key: studioKey, mayConnectHere: true)
    remembered.device = .mac
    let found = FoundMac(name: "Studio's iPad", address: "studio.local", online: true)
    var directory = MacDirectory(paired: [remembered], onNetwork: [found])
    directory.answered("studio.local", with: studioKey)
    let row = try #require(directory.listed.first { $0.address == "studio.local" })
    #expect(row.device == .mac)
    #expect(row.pairedKey == nil)
  }
}
