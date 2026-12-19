import EchoWire
import Foundation
import Testing

/// The lists a message counts in its first byte: none is a list, the most is read, and a count past it is refused
/// before anything after it is read.
struct CountedListTests {
  private static let display = DisplayInfo(
    id: 1,
    name: "",
    pixelWidth: 1,
    pixelHeight: 1,
    pointWidth: 1,
    pointHeight: 1
  )

  // A body as the reader sees it: the message's bytes past its header.
  private static func body(_ message: ControlMessage) -> Data {
    let bytes = message.encoded()
    return Data(bytes.dropFirst(Framing.headerSize))
  }

  @Test("no displays, no routes and no tailnet Macs are each a count of 0 and nothing after it, read back as none")
  func empty() throws {
    let lists: [(UInt8, ControlMessage)] = [
      (7, .displays(Displays(firstOf: []))),
      (20, .routes(Routes(firstOf: []))),
      (28, .tailnetMacs(TailnetMacs(firstOf: []))),
    ]
    for (kind, message) in lists {
      #expect(Self.body(message) == Data([0]))
      #expect(try ControlMessage.decode(kind: kind, body: Data([0])) == message)
    }
  }

  @Test("16 displays and 8 routes, the most, are read back as written")
  func most() throws {
    let displays = ControlMessage.displays(
      Displays(firstOf: Array(repeating: Self.display, count: Displays.most))
    )
    #expect(Self.body(displays)[0] == 16)
    #expect(try ControlMessage.decode(kind: 7, body: Self.body(displays)) == displays)
    let route = try #require(TailnetRoute(.ipv4, bytes: [100, 64, 0, 1]))
    let routes = ControlMessage.routes(Routes(firstOf: Array(repeating: route, count: Routes.most)))
    #expect(Self.body(routes)[0] == 8)
    #expect(try ControlMessage.decode(kind: 20, body: Self.body(routes)) == routes)
  }

  @Test("a count of 255 is refused as a value past the most, not as a list cut short, for every counted list")
  func largestCount() {
    for kind: UInt8 in [7, 20, 28] {
      #expect(throws: WireError.unknownValue) {
        try ControlMessage.decode(kind: kind, body: Data([255]))
      }
    }
  }

  @Test("a count the entries after it don't fill is a list cut short")
  func countPastEntries() {
    for kind: UInt8 in [7, 20, 28] {
      #expect(throws: WireError.truncated) {
        try ControlMessage.decode(kind: kind, body: Data([1]))
      }
    }
  }
}
