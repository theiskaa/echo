import EchoWire
import Foundation
import Testing

struct MacThingsTests {
  // A body as the reader sees it: the message's bytes past its header.
  private static func body(_ message: ControlMessage) -> Data {
    let bytes = message.encoded()
    return Data(bytes.dropFirst(Framing.headerSize))
  }

  @Test("more windows, apps and commands than a message holds go cut, the first of each, and read back so")
  func cut() throws {
    let numbers: Range<UInt32> = 0..<1_100
    let windows = numbers.prefix(70)
      .map { MacWindow(id: $0, display: 1, app: "A", title: "\($0)") }
    let apps = numbers.map(String.init)
    let things = MacThings(ask: 1, firstOf: windows, apps: apps)
    #expect(things.windows == Array(windows.prefix(64)))
    #expect(things.apps == Array(apps.prefix(512)))
    #expect(try ControlMessage.decode(kind: 43, body: Self.body(.things(things))) == .things(things))
    let commands = numbers.map { MenuCommand(menu: "File", title: "\($0)") }
    let menus = MenuCommands(ask: 1, firstOf: commands)
    #expect(menus.list == Array(commands.prefix(1_024)))
    #expect(try ControlMessage.decode(kind: 44, body: Self.body(.commands(menus))) == .commands(menus))
  }

  @Test("long names never make a list hold up the clock: 16 KiB of windows and apps, 32 KiB of commands")
  func longNames() {
    let long = String(repeating: "é", count: 300)
    let numbers: Range<UInt32> = 0..<64
    let windows = numbers.map { MacWindow(id: $0, display: 1, app: long, title: long) }
    let things = MacThings(ask: 1, firstOf: windows, apps: Array(repeating: long, count: 512))
    #expect(!things.windows.isEmpty)
    #expect(Self.body(.things(things)).count <= 16 * 1_024 + 7)
    let command = MenuCommand(menu: long, title: long, keys: long)
    let menus = MenuCommands(ask: 1, firstOf: Array(repeating: command, count: 1_024))
    #expect(!menus.list.isEmpty)
    #expect(Self.body(.commands(menus)).count <= 32 * 1_024 + 6)
  }

  @Test("an icon too large to go is told as none, and one said to be larger is refused before it is read")
  func icon() {
    let wanted = AppIconWanted(ask: 1, app: 2)
    #expect(AppIcon(answering: wanted, png: Data(count: AppIcon.longest)).png.count == AppIcon.longest)
    #expect(AppIcon(answering: wanted, png: Data(count: AppIcon.longest + 1)).png.isEmpty)
    #expect(throws: WireError.unknownValue) {
      try ControlMessage.decode(kind: 47, body: Data([1, 0, 0, 0, 2, 0, 1, 64]))
    }
  }

  @Test("a count past the most is refused before anything after it is read")
  func countPastMost() {
    let bodies: [(UInt8, [UInt8])] = [
      (43, [1, 0, 0, 0, 65]), (43, [1, 0, 0, 0, 0, 1, 2]), (44, [1, 0, 0, 0, 1, 4]),
    ]
    for (kind, body) in bodies {
      #expect(throws: WireError.unknownValue) {
        try ControlMessage.decode(kind: kind, body: Data(body))
      }
    }
  }

  @Test("a thing of a kind this version doesn't know is refused, not taken for another")
  func unknownKind() {
    let body: [UInt8] = [1, 0, 0, 0, 4, 0, 0, 0, 0] + Array(repeating: 0, count: 8)
    #expect(throws: WireError.unknownValue) {
      try InputMessage.decode(kind: 12, body: Data(body))
    }
  }
}
