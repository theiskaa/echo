import Foundation
import Testing

@testable import EchoLink

struct KeptFolderTests {
  private let manager = FileManager.default
  private let root = FileManager.default.temporaryDirectory
    .appending(path: UUID().uuidString, directoryHint: .isDirectory)
  private let now = Date(timeIntervalSince1970: 1_000_000)

  private var arrived: URL {
    root.appending(path: "arrived", directoryHint: .isDirectory)
  }

  private var kept: URL {
    root.appending(path: "kept", directoryHint: .isDirectory)
  }

  // Items that arrived, by name, each holding its name.
  private func arrive(_ names: [String]) throws -> [URL] {
    try manager.createDirectory(at: arrived, withIntermediateDirectories: true)
    return try names.map { name in
      let item = arrived.appending(path: name)
      try Data(name.utf8)
        .write(to: item)
      return item
    }
  }

  private func listed(_ folder: URL) -> [String] {
    let names = try? manager.contentsOfDirectory(atPath: folder.path(percentEncoded: false))
    return names?.sorted() ?? []
  }

  private func exists(_ item: URL) -> Bool {
    manager.fileExists(atPath: item.path(percentEncoded: false))
  }

  @Test("items kept that were never handed over go, with the folder made for them, and nothing else kept or arriving")
  func forget() throws {
    defer { try? manager.removeItem(at: root) }
    let items = try arrive(["a.txt", "b.txt", "c.txt"])
    let first = KeptFolder.keep([items[0]], in: kept, now: now)
    let second = KeptFolder.keep([items[1]], in: kept, now: now)
    KeptFolder.forget(first)
    let left = second.urls[0]
      .deletingLastPathComponent()
    #expect(listed(kept) == [left.lastPathComponent])
    #expect(exists(second.urls[0]))
    #expect(exists(items[2]))
  }

  @Test("a transfer kept under the name and time of one moved away since is never thrown away by forgetting that one")
  func forgetOnlyWhatWasMoved() throws {
    defer { try? manager.removeItem(at: root) }
    let first = KeptFolder.keep(try arrive(["a.txt"]), in: kept, now: now)
    let folder = first.urls[0]
      .deletingLastPathComponent()
    try manager.moveItem(at: folder, to: root.appending(path: "moved", directoryHint: .isDirectory))
    let second = KeptFolder.keep(try arrive(["a.txt"]), in: kept, now: now)
    #expect(second.urls == first.urls)
    KeptFolder.forget(first)
    #expect(exists(second.urls[0]))
    #expect(listed(kept) == [folder.lastPathComponent])
  }

  @Test("a folder kept with something put in it since stays, with that, once the items moved there are forgotten")
  func forgetLeavesWhatCameSince() throws {
    defer { try? manager.removeItem(at: root) }
    let first = KeptFolder.keep(try arrive(["a.txt"]), in: kept, now: now)
    let folder = first.urls[0]
      .deletingLastPathComponent()
    try Data("other".utf8)
      .write(to: folder.appending(path: "other.txt"))
    KeptFolder.forget(first)
    #expect(listed(folder) == ["other.txt"])
  }

  @Test("no folder is left in the kept folder for items none of which could be moved there")
  func keepNothingMoved() throws {
    defer { try? manager.removeItem(at: root) }
    try manager.createDirectory(at: arrived, withIntermediateDirectories: true)
    let missing = arrived.appending(path: "gone.txt")
    let kept = KeptFolder.keep([missing], in: kept, now: now)
    #expect(kept.urls == [missing])
    #expect(listed(self.kept).isEmpty)
  }

  @Test("a folder kept with something put inside it since keeps that, and its own folders that hold it, when forgotten")
  func forgetLeavesWhatCameInside() throws {
    defer { try? manager.removeItem(at: root) }
    let project = arrived.appending(path: "Project", directoryHint: .isDirectory)
    try manager.createDirectory(at: project.appending(path: "inner"), withIntermediateDirectories: true)
    try Data("a".utf8)
      .write(to: project.appending(path: "a.txt"))
    try Data("b".utf8)
      .write(to: project.appending(path: "inner/b.txt"))
    try Data("c".utf8)
      .write(to: project.appending(path: "c.txt"))
    let first = KeptFolder.keep([project], in: kept, now: now)
    let moved = first.urls[0]
    try Data("notes".utf8)
      .write(to: moved.appending(path: "inner/notes.txt"))
    KeptFolder.forget(first)
    #expect(listed(moved) == ["inner"])
    #expect(listed(moved.appending(path: "inner")) == ["notes.txt"])
  }

  @Test("an item whose contents can't be read where it arrived stays there, and no folder is left for it")
  func keepUnreadableStays() throws {
    let locked = arrived.appending(path: "locked", directoryHint: .isDirectory)
    defer {
      try? manager.setAttributes([.posixPermissions: 0o700], ofItemAtPath: locked.path(percentEncoded: false))
      try? manager.removeItem(at: root)
    }
    try manager.createDirectory(at: locked, withIntermediateDirectories: true)
    try Data("a".utf8)
      .write(to: locked.appending(path: "a.txt"))
    try manager.setAttributes([.posixPermissions: 0o300], ofItemAtPath: locked.path(percentEncoded: false))
    let kept = KeptFolder.keep([locked], in: kept, now: now)
    #expect(kept.urls == [locked])
    #expect(listed(self.kept).isEmpty)
  }
}
