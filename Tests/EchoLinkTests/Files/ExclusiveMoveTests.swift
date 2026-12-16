import Foundation
import System
import Testing

@testable import EchoLink

struct ExclusiveMoveTests {
  // A folder of its own on the disk for one test, with a folder to move from and one to move into; the caller removes
  // it.
  private static func places() throws -> (root: URL, from: URL, into: URL) {
    let root = FileManager.default.temporaryDirectory
      .appending(path: UUID().uuidString, directoryHint: .isDirectory)
    let from = root.appending(path: "from", directoryHint: .isDirectory)
    let into = root.appending(path: "into", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: from, withIntermediateDirectories: true)
    try FileManager.default.createDirectory(at: into, withIntermediateDirectories: true)
    return (root, from, into)
  }

  private static func opened(_ folder: URL) throws -> FileDescriptor {
    try FileDescriptor.open(FilePath(folder.path(percentEncoded: false)), .readOnly, options: [.directory])
  }

  private static func exists(_ url: URL) -> Bool {
    FileManager.default.fileExists(atPath: url.path(percentEncoded: false))
  }

  @Test("a name that goes through a link, on either side, is never moved through it")
  func noLinkFollowed() throws {
    let (root, from, into) = try Self.places()
    defer { try? FileManager.default.removeItem(at: root) }
    let real = root.appending(path: "real", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: real, withIntermediateDirectories: false)
    try Data("a".utf8)
      .write(to: real.appending(path: "a.txt"))
    try Data("b".utf8)
      .write(to: from.appending(path: "b.txt"))
    try FileManager.default.createSymbolicLink(at: from.appending(path: "inner"), withDestinationURL: real)
    try FileManager.default.createSymbolicLink(at: into.appending(path: "inner"), withDestinationURL: real)
    let source = try Self.opened(from)
    defer { try? source.close() }
    let folder = try Self.opened(into)
    defer { try? folder.close() }
    #expect(ExclusiveMove.live.move("inner/a.txt", source, "a.txt", folder) == .failed)
    #expect(ExclusiveMove.live.move("b.txt", source, "inner/b.txt", folder) == .failed)
    #expect(Self.exists(real.appending(path: "a.txt")))
    #expect(!Self.exists(real.appending(path: "b.txt")))
    #expect(Self.exists(from.appending(path: "b.txt")))
  }

  @Test("a held folder moved elsewhere, to a name past plain letters, is placed where it is now")
  func placeFollowsTheFolder() throws {
    let (root, _, into) = try Self.places()
    defer { try? FileManager.default.removeItem(at: root) }
    let folder = try Self.opened(into)
    defer { try? folder.close() }
    let moved = root.appending(path: "Isa’s Mac é", directoryHint: .isDirectory)
    try FileManager.default.moveItem(at: into, to: moved)
    let place = try #require(ExclusiveMove.live.place(folder))
    #expect(place.resolvingSymlinksInPath() == moved.resolvingSymlinksInPath())
  }
}
