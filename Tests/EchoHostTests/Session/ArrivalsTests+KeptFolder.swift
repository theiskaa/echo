import EchoLink
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoHost

// Files dropped into a real folder and kept as this Mac keeps them: what is handed over must outlast the session's
// folder, which goes as the session ends.
extension ArrivalsTests {
  private static let three = FileTree([
    "/d": .folder,
    "/d/a.txt": .file(Data("a".utf8), runs: false),
    "/d/b.txt": .file(Data("b".utf8), runs: false),
    "/d/c.txt": .file(Data("c".utf8), runs: false),
  ])
  private static let items = ["/d/a.txt", "/d/b.txt", "/d/c.txt"]

  @Test("files dropped, or shown when nothing took them, are still there once the session's folder is gone")
  func handedOverOutlastsSession() async throws {
    for takes in [true, false] {
      let disk = try KeptOnDisk()
      defer { disk.remove() }
      let hands = FakeHands()
      hands.takesDrops.withLock { $0 = takes }
      let landing = FakeLanding(onDisk: disk)
      let end = try await drop(Self.items, from: Self.three.source, hands: hands, landing: landing)
      #expect(end == .landed(FileLanding(outcome: takes ? .dropped : .shown, name: "a.txt")))
      #expect(landing.cleared.withLock { $0 } == 1)
      let handed = takes ? hands.drops.withLock { $0.flatMap { $0 } } : landing.revealed.withLock { $0.flatMap { $0 } }
      #expect(handed.map(\.lastPathComponent) == ["a.txt", "b.txt", "c.txt"])
      #expect(handed.allSatisfy(disk.holds))
    }
  }

  @Test("a drop with one of three items that couldn't be kept hands none over, says so, and the two kept stay kept")
  func dropOneOfThreeLeft() async throws {
    let disk = try KeptOnDisk(locking: ["b.txt"])
    defer { disk.remove() }
    let hands = FakeHands()
    hands.takesDrops.withLock { $0 = true }
    let landing = FakeLanding(onDisk: disk)
    let heard = Recorder<String>()
    let end = try await drop(
      Self.items,
      from: Self.three.source,
      hands: hands,
      landing: landing,
      arrived: { name, _ in heard.record(name) }
    )
    withKnownIssue("a keep that fails hands over where the files arrived") {
      #expect(end == .failed(.couldntWrite))
      #expect(hands.drops.withLock { $0.isEmpty })
      #expect(heard.all.isEmpty)
    }
    #expect(landing.revealed.withLock { $0.isEmpty })
    #expect(try disk.keptNames() == ["a.txt", "c.txt"])
  }

  @Test("files sent to be kept that couldn't be kept are never saved or shown, and the viewer hears so")
  func sentNoneKept() async throws {
    let disk = try KeptOnDisk(keptBlocked: true)
    defer { disk.remove() }
    let landing = FakeLanding(onDisk: disk)
    let end = try await drop(Self.items, from: Self.three.source, as: .kept, landing: landing)
    withKnownIssue("a keep that fails hands over where the files arrived") {
      #expect(end == .failed(.couldntWrite))
      #expect(landing.sentSaved.withLock { $0.isEmpty })
    }
    #expect(landing.revealed.withLock { $0.isEmpty })
  }
}
