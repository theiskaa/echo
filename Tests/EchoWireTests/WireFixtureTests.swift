import EchoWire
import Foundation
import Testing

struct WireFixtureTests {
  // Written from the wire's description alone, by a second encoder, so the Swift one is checked against it.
  private static func folder(_ version: String = "v5") throws -> URL {
    try #require(Bundle.module.resourceURL)
      .appending(path: "Fixtures/\(version)")
  }

  // Version 3's hello and welcome, as its Macs still send them: only these two of its messages are kept.
  @Test(
    "a hello and a welcome from a version 3 Mac read as another version, so either Mac can say which to update",
    arguments: ["control-hello", "control-welcome"]
  )
  func versionThree(_ name: String) throws {
    let folder = try Self.folder("v3")
    let bytes = try Data(contentsOf: folder.appending(path: "\(name).bin"))
    let (_, kind) = try Framing.header(bytes.prefix(Framing.headerSize), on: .control)
    #expect(throws: WireError.otherVersion(3)) {
      try ControlMessage.decode(kind: kind, body: bytes.dropFirst(Framing.headerSize))
    }
  }

  @Test(
    "a hello and a welcome from a version 4 device read as another version, so either side can say which to update",
    arguments: ["control-hello", "control-welcome"]
  )
  func versionFour(_ name: String) throws {
    let folder = try Self.folder("v4")
    let bytes = try Data(contentsOf: folder.appending(path: "\(name).bin"))
    let (_, kind) = try Framing.header(bytes.prefix(Framing.headerSize), on: .control)
    #expect(throws: WireError.otherVersion(4)) {
      try ControlMessage.decode(kind: kind, body: bytes.dropFirst(Framing.headerSize))
    }
  }

  // Version 5 added the device kind to hello, the ask to viewport, the answers to stream started and the place to a
  // move, a click and a scroll, and a paste of text with its ⌘V, which version 4 hasn't.
  @Test("every message of version 4 but welcome and the six that gained a field is the same bytes in version 5")
  func versionFourKept() throws {
    let four = try Self.folder("v4")
    let five = try Self.folder()
    let changed: Set = [
      "control-hello", "control-welcome", "control-viewport", "control-stream-started", "input-pointer", "input-click",
      "input-scroll",
    ]
    let names = try FileManager.default.contentsOfDirectory(atPath: four.path(percentEncoded: false))
      .filter { $0.hasSuffix(".bin") }
      .map { String($0.dropLast(4)) }
    #expect(changed.isSubset(of: names))
    for name in names where !changed.contains(name) {
      let old = try Data(contentsOf: four.appending(path: "\(name).bin"))
      let new = try Data(contentsOf: five.appending(path: "\(name).bin"))
      #expect(old == new, "\(name)")
    }
  }

  @Test("every message is exactly its fixture's bytes and reads back from them", arguments: Sample.all)
  func fixture(_ sample: Sample) throws {
    let folder = try Self.folder()
    let bytes = try Data(contentsOf: folder.appending(path: "\(sample.name).bin"))
    #expect(try sample.encoded() == bytes)
    guard let lane = sample.lane else {
      #expect(try sample.readsBack(0, bytes))
      return
    }
    let (length, kind) = try Framing.header(bytes.prefix(Framing.headerSize), on: lane)
    #expect(length == bytes.count - Framing.headerSize)
    #expect(try sample.readsBack(kind, bytes.dropFirst(Framing.headerSize)))
  }

  @Test("every fixture on disk has a sample, so none is left untested")
  func everyFixture() throws {
    let folder = try Self.folder()
    let names = try FileManager.default.contentsOfDirectory(atPath: folder.path(percentEncoded: false))
      .filter { $0.hasSuffix(".bin") }
      .map { String($0.dropLast(4)) }
    #expect(Set(names) == Set(Sample.all.map(\.name)))
  }
}
