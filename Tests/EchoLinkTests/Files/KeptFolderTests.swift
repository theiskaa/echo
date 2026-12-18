import Foundation
import System
import Testing

@testable import EchoLink

struct KeptFolderTests {
  @Test("items are kept in a folder of their own for each transfer, and one that couldn't be moved is left")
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
    let moved = try #require(first.moved.first)
    let transfer = moved.deletingLastPathComponent()
    let parent = transfer.deletingLastPathComponent()
    #expect(parent.lastPathComponent == "kept")
    #expect(manager.fileExists(atPath: moved.path(percentEncoded: false)))
    #expect(first.moved.count == 1)
    #expect(first.left == [missing])
  }

  @Test("a transfer's folder nothing moved into goes, so the kept folder's newest transfer stays the one before")
  func emptyFolderGoes() throws {
    let manager = FileManager.default
    let root = manager.temporaryDirectory
      .appending(path: UUID().uuidString, directoryHint: .isDirectory)
    defer { try? manager.removeItem(at: root) }
    let kept = root.appending(path: "kept")
    let missing = [root.appending(path: "gone.txt")]
    let now = Date(timeIntervalSince1970: 1_000_000)
    #expect(KeptFolder.keep(missing, in: kept, now: now) == KeptItems(moved: [], left: missing))
    #expect(try manager.contentsOfDirectory(atPath: kept.path(percentEncoded: false)).isEmpty)
  }

  @Test("when the transfer's folder can't be made in the kept folder, every item is left where it arrived")
  func noFolder() throws {
    let manager = FileManager.default
    let root = manager.temporaryDirectory
      .appending(path: UUID().uuidString, directoryHint: .isDirectory)
    defer { try? manager.removeItem(at: root) }
    try manager.createDirectory(at: root, withIntermediateDirectories: true)
    let kept = root.appending(path: "kept")
    try Data()
      .write(to: kept)
    let items = [root.appending(path: "a.txt"), root.appending(path: "b.txt")]
    let now = Date(timeIntervalSince1970: 1_000_000)
    #expect(KeptFolder.keep(items, in: kept, now: now) == KeptItems(moved: [], left: items))
  }

  @Test("a prune leaves the kept folder to another at work in it, in this copy of Echo or another")
  func onePruneAtATime() throws {
    let manager = FileManager.default
    let root = manager.temporaryDirectory
      .appending(path: UUID().uuidString, directoryHint: .isDirectory)
    defer { try? manager.removeItem(at: root) }
    let stale = root.appending(path: "2026-12-01 at 10.31.05", directoryHint: .isDirectory)
    try manager.createDirectory(at: stale, withIntermediateDirectories: true)
    let made = try #require(try stale.resourceValues(forKeys: [.creationDateKey]).creationDate)
    let now = made.addingTimeInterval(Keeping.longest + 1)
    let path = FilePath(root.path(percentEncoded: false))
    let other = try FileDescriptor.open(path, .readOnly, options: .directory)
    defer { try? other.close() }
    #expect(flock(other.rawValue, LOCK_SH | LOCK_NB) == 0)
    KeptFolder.prune(root, now: now)
    #expect(manager.fileExists(atPath: stale.path(percentEncoded: false)))
    #expect(flock(other.rawValue, LOCK_UN) == 0)
    KeptFolder.prune(root, now: now)
    #expect(!manager.fileExists(atPath: stale.path(percentEncoded: false)))
  }
}
