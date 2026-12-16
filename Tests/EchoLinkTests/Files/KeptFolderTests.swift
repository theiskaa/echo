import Foundation
import Testing

@testable import EchoLink

struct KeptFolderTests {
  @Test("items are kept in a folder of their own for each transfer, and one that couldn't be moved is where it arrived")
  func keep() throws {
    let manager = FileManager.default
    let root = manager.temporaryDirectory
      .appending(path: UUID().uuidString, directoryHint: .isDirectory)
    defer { try? manager.removeItem(at: root) }
    let (arrived, kept) = (root.appending(path: "arrived"), root.appending(path: "kept"))
    try manager.createDirectory(at: arrived, withIntermediateDirectories: true)
    try Data("a".utf8)
      .write(to: arrived.appending(path: "a.txt"))
    let missing = arrived.appending(path: "gone.txt")
    let now = Date(timeIntervalSince1970: 1_000_000)
    let first = KeptFolder.keep([arrived.appending(path: "a.txt"), missing], in: kept, now: now)
    let transfer = first[0].deletingLastPathComponent()
    let parent = transfer.deletingLastPathComponent()
    #expect(parent.lastPathComponent == "kept")
    #expect(manager.fileExists(atPath: first[0].path(percentEncoded: false)))
    #expect(first[1] == missing)
  }
}
