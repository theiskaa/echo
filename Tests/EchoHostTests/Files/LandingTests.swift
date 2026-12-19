import Foundation
import Testing

@testable import EchoHost

struct LandingTests {
  @Test("files sent to be kept go into a folder made for them, under a free name beside one already there")
  func sentFreeNames() throws {
    let root = FileManager.default.temporaryDirectory
      .appending(path: UUID().uuidString, directoryHint: .isDirectory)
    defer { try? FileManager.default.removeItem(at: root) }
    let kept = root.appending(path: "Dropped", directoryHint: .isDirectory)
    let sent = root.appending(path: "Downloads/Echo", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: kept, withIntermediateDirectories: true)
    let first = kept.appending(path: "report.pdf")
    try Data("new".utf8)
      .write(to: first)
    let landing = Landing.live(
      at: root.appending(path: "Arriving", directoryHint: .isDirectory),
      holding: root.appending(path: "Held", directoryHint: .isDirectory),
      keeping: kept,
      sending: sent
    )
    let saved = landing.saveSent([first])
    #expect(saved.moved.map(\.lastPathComponent) == ["report.pdf"])
    let second = kept.appending(path: "report.pdf")
    try Data("newer".utf8)
      .write(to: second)
    let again = landing.saveSent([second])
    #expect(again.moved.map(\.lastPathComponent) == ["report 2.pdf"])
    #expect(try Data(contentsOf: sent.appending(path: "report.pdf")) == Data("new".utf8))
    #expect(try Data(contentsOf: sent.appending(path: "report 2.pdf")) == Data("newer".utf8))
  }
}
