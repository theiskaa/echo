import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoHost

extension ArrivalsTests {
  @Test("files sent to be kept are saved in Downloads, in Echo, and nothing is dropped or pasted")
  func keptSaved() async throws {
    hands.takesDrops.withLock { $0 = true }
    let heard = Recorder<String>()
    let end = try await drop(as: .kept, arrived: { name, count in heard.record("\(name) \(count)") })
    #expect(end == .landed(FileLanding(outcome: .saved, name: "report.pdf")))
    #expect(landing.sentSaved.withLock { $0 } == [[URL(filePath: "/kept/report.pdf")]])
    #expect(hands.drops.withLock { $0.isEmpty } && hands.pasted.withLock { $0.isEmpty })
    #expect(landing.saved.withLock { $0.isEmpty } && landing.revealed.withLock { $0.isEmpty })
    #expect(heard.all == ["report.pdf 1"])
  }

  @Test("files sent to be kept that can't be saved there are shown in Finder where they wait, and never placed")
  func keptShown() async throws {
    hands.takesDrops.withLock { $0 = true }
    landing.sentStays.withLock { $0 = ["report.pdf"] }
    let end = try await drop(as: .kept)
    #expect(end == .landed(FileLanding(outcome: .shown, name: "report.pdf")))
    #expect(landing.revealed.withLock { $0 } == [[URL(filePath: "/kept/report.pdf")]])
    #expect(hands.drops.withLock { $0.isEmpty } && hands.pasted.withLock { $0.isEmpty })
  }

  @Test("of files sent to be kept that were saved only in part, one that is shown is named")
  func keptPartWay() async throws {
    landing.sentStays.withLock { $0 = ["b.txt"] }
    let tree = FileTree([
      "/d": .folder, "/d/a.txt": .file(Data("a".utf8), runs: false), "/d/b.txt": .file(Data("b".utf8), runs: false),
    ])
    let end = try await drop(["/d/a.txt", "/d/b.txt"], from: tree.source, as: .kept)
    #expect(end == .landed(FileLanding(outcome: .shown, name: "b.txt")))
  }

  @Test("files sent to be kept that are saved where it can't be told for sure are said saved, and nothing is shown")
  func keptSavedUnplaced() async throws {
    landing.sentUnplaced.withLock { $0 = ["report.pdf"] }
    let end = try await drop(as: .kept)
    #expect(end == .landed(FileLanding(outcome: .saved, name: "report.pdf")))
    #expect(landing.revealed.withLock { $0.isEmpty })
  }

  @Test("a viewer that asks hears that this Mac keeps sent files, before the reply to its next clock probe")
  func keepsAnswered() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    async let session: Void = SessionFixture.run(host)
    try await viewer.control.send(.keepsSentFilesWanted(KeepsSentFilesWanted()))
    try await viewer.control.send(.clockProbe(ClockProbe(id: 1, sent: 42)))
    var heard: [ControlMessage] = []
    while true {
      let message = try await viewer.control.receive()
      if case .clockReply = message {
        break
      }
      heard.append(message)
    }
    #expect(heard.contains(.keepsSentFiles(KeepsSentFiles())))
    close()
    _ = await session
  }
}
