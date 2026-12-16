import Foundation
import Testing

@testable import EchoLink

struct KeptFolderTests {
  @Test("items kept that were never handed over go, with the folder made for them, and nothing else kept or arriving")
  func forget() throws {
    let manager = FileManager.default
    let root = manager.temporaryDirectory
      .appending(path: UUID().uuidString, directoryHint: .isDirectory)
    defer { try? manager.removeItem(at: root) }
    let (arrived, kept) = (root.appending(path: "arrived"), root.appending(path: "kept"))
    try manager.createDirectory(at: arrived, withIntermediateDirectories: true)
    for name in ["a.txt", "b.txt", "c.txt"] {
      try Data(name.utf8)
        .write(to: arrived.appending(path: name))
    }
    let now = Date(timeIntervalSince1970: 1_000_000)
    let first = KeptFolder.keep([arrived.appending(path: "a.txt")], in: kept, now: now)
    let second = KeptFolder.keep([arrived.appending(path: "b.txt")], in: kept, now: now)
    KeptFolder.forget(first + [arrived.appending(path: "c.txt")], in: kept)
    let left = second[0].deletingLastPathComponent()
    #expect(try manager.contentsOfDirectory(atPath: kept.path(percentEncoded: false)) == [left.lastPathComponent])
    #expect(manager.fileExists(atPath: second[0].path(percentEncoded: false)))
    let untouched = arrived.appending(path: "c.txt")
    #expect(manager.fileExists(atPath: untouched.path(percentEncoded: false)))
  }
}
