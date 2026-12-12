import EchoWire
import Foundation
import Testing

struct TailnetMacsTests {
  // One Mac named "work" at 100.101.102.103.
  private static let work: [UInt8] = [4] + Array("work".utf8) + [2, 100, 101, 102, 103]

  private func read(_ body: [UInt8]) throws -> ControlMessage {
    try ControlMessage.decode(kind: 28, body: Data(body))
  }

  @Test("24 Macs are read, and 25 refused")
  func most() throws {
    let entries = Array(repeating: Self.work, count: 25)
    let first = entries.prefix(24)
    let read = try read([24] + first.flatMap(\.self))
    #expect(read == .tailnetMacs(TailnetMacs(firstOf: Array(repeating: try #require(Self.mac), count: 24))))
    #expect(throws: WireError.unknownValue) {
      try self.read([25] + entries.flatMap(\.self))
    }
  }

  @Test("a name outside its rule is refused: empty, over 63 bytes, a dot, or a letter outside ASCII")
  func badName() {
    let names = ["", String(repeating: "a", count: 64), "work.tail1234.ts.net", "wörk", "work studio"]
    for name in names {
      #expect(throws: WireError.self) {
        try self.read([1, UInt8(name.utf8.count)] + Array(name.utf8) + [2, 100, 101, 102, 103])
      }
    }
  }

  @Test("a Mac given by a name alone, with no address, is refused")
  func nameOnly() {
    let route = Array("work.tail1234.ts.net".utf8)
    #expect(throws: WireError.unknownValue) {
      try self.read([1, 4] + Array("work".utf8) + [1, UInt8(route.count)] + route)
    }
  }

  @Test("an address outside Tailscale's ranges is refused, so a list can't steer a viewer off the tailnet")
  func outsideTailnet() {
    let addresses: [[UInt8]] = [
      [2, 192, 168, 1, 20], [2, 100, 128, 0, 1], [2, 100, 63, 255, 255],
      [3, 0xFD, 0x7A, 0x11, 0x5C, 0xA1, 0xE1] + Array(repeating: 0, count: 10),
    ]
    for address in addresses {
      #expect(throws: WireError.unknownValue) {
        try self.read([1, 4] + Array("work".utf8) + address)
      }
    }
  }

  @Test("only the viewer asks for the tailnet's Macs, and only the shared Mac sends them")
  func senders() {
    #expect(ControlMessage.tailnetWanted(TailnetWanted()).sender == .viewer)
    #expect(ControlMessage.tailnetMacs(TailnetMacs(firstOf: [])).sender == .sharedMac)
  }

  private static var mac: TailnetMac? {
    let route = TailnetRoute(.ipv4, bytes: [100, 101, 102, 103])
    return route.flatMap { TailnetMac(name: "work", route: $0) }
  }
}
