import EchoLink
import Foundation
import Synchronization
import Testing

struct ArrivalFolderTests {
  @Test("a folder of arrivals that couldn't be removed is never said to be cleared, and one removed is")
  func clearedOnlyOnceGone() throws {
    let root = FileManager.default.temporaryDirectory
      .appending(path: UUID().uuidString, directoryHint: .isDirectory)
    let visit = root.appending(path: "visit", directoryHint: .isDirectory)
    let locked = visit.appending(path: "locked.txt")
    defer {
      try? FileManager.default.setAttributes([.immutable: false], ofItemAtPath: locked.path(percentEncoded: false))
      try? FileManager.default.removeItem(at: root)
    }
    let cleared = Mutex(0)
    let folder = ArrivalFolder.disk(
      at: visit,
      keep: { KeptItems(moved: [], left: $0) },
      cleared: { cleared.withLock { $0 += 1 } }
    )
    try FileManager.default.createDirectory(at: visit, withIntermediateDirectories: true)
    try Data("a".utf8)
      .write(to: locked)
    try FileManager.default.setAttributes([.immutable: true], ofItemAtPath: locked.path(percentEncoded: false))
    folder.clear()
    #expect(cleared.withLock { $0 } == 0)
    try FileManager.default.setAttributes([.immutable: false], ofItemAtPath: locked.path(percentEncoded: false))
    folder.clear()
    #expect(cleared.withLock { $0 } == 1)
    #expect(!FileManager.default.fileExists(atPath: visit.path(percentEncoded: false)))
  }

  @Test("a folder of arrivals that can't be reached to remove is never said to be cleared")
  func notClearedOutOfReach() throws {
    let root = FileManager.default.temporaryDirectory
      .appending(path: UUID().uuidString, directoryHint: .isDirectory)
    let visit = root.appending(path: "visit", directoryHint: .isDirectory)
    defer {
      try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: root.path(percentEncoded: false))
      try? FileManager.default.removeItem(at: root)
    }
    let cleared = Mutex(0)
    let folder = ArrivalFolder.disk(
      at: visit,
      keep: { KeptItems(moved: [], left: $0) },
      cleared: { cleared.withLock { $0 += 1 } }
    )
    try FileManager.default.createDirectory(at: visit, withIntermediateDirectories: true)
    try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: root.path(percentEncoded: false))
    folder.clear()
    #expect(cleared.withLock { $0 } == 0)
    try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: root.path(percentEncoded: false))
    #expect(FileManager.default.fileExists(atPath: visit.path(percentEncoded: false)))
  }

  @Test("the room left is read anew each time, so what arrived since counts")
  func roomReadAnew() throws {
    let visit = FileManager.default.temporaryDirectory
      .appending(path: UUID().uuidString, directoryHint: .isDirectory)
    defer { try? FileManager.default.removeItem(at: visit) }
    let folder = ArrivalFolder.disk(at: visit, keep: { KeptItems(moved: [], left: $0) })
    let before = try #require(folder.room())
    try Data(repeating: 1, count: 64 << 20)
      .write(to: visit.appending(path: "movie.mov"))
    #expect(try #require(folder.room()) != before)
  }
}
