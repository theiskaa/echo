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

  @Test("an address in the 4via6 range is refused, as it reaches devices behind a subnet router, not the tailnet's")
  func via6() throws {
    let via6: [UInt8] = [3, 0xFD, 0x7A, 0x11, 0x5C, 0xA1, 0xE0, 0x0B, 0x1A, 0, 1, 0xC0, 0xA8, 1, 5, 0, 0]
    #expect(throws: WireError.unknownValue) {
      try self.read([1, 4] + Array("work".utf8) + via6)
    }
    let beside: [UInt8] = [3, 0xFD, 0x7A, 0x11, 0x5C, 0xA1, 0xE0, 0x0B, 0x1B] + Array(repeating: 0, count: 8)
    #expect(throws: Never.self) {
      try self.read([1, 4] + Array("work".utf8) + beside)
    }
  }

  @Test("a list cut short, one with bytes after it, and an ask with any body are refused")
  func cutAndLeftover() {
    let one = [1] + Self.work
    for length in 1..<one.count {
      #expect(throws: WireError.truncated) {
        try self.read(Array(one.prefix(length)))
      }
    }
    #expect(throws: WireError.self) {
      try self.read([2] + Self.work)
    }
    #expect(throws: WireError.leftover(1)) {
      try self.read(one + [0])
    }
    #expect(throws: WireError.leftover(1)) {
      try ControlMessage.decode(kind: 27, body: Data([0]))
    }
  }

  @Test("a route of a kind no version defines is refused")
  func unknownKind() {
    for kind: UInt8 in [0, 4, 255] {
      #expect(throws: WireError.unknownValue) {
        try self.read([1, 4] + Array("work".utf8) + [kind, 100, 101, 102, 103])
      }
    }
  }

  @Test("an empty list reads as none, and a name of exactly 63 bytes is taken")
  func edges() throws {
    #expect(try read([0]) == .tailnetMacs(TailnetMacs(firstOf: [])))
    let name = String(repeating: "a", count: 63)
    let read = try read([1, 63] + Array(name.utf8) + [2, 100, 101, 102, 103])
    guard case .tailnetMacs(let macs) = read else {
      Issue.record("not a list")
      return
    }
    #expect(macs.list.map(\.name) == [name])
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
