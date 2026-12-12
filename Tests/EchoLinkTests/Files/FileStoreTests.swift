import EchoLink
import Foundation
import Testing

struct FileStoreTests {
  @Test("a path longer than macOS takes doesn't fit, so writing it fails rather than being cut")
  func longPath() {
    let folder = "/Users/someone/Library/Application Support/Echo/Arriving/1"
    #expect(FileStore.fits(folder, ["proj", "a.txt"]))
    #expect(!FileStore.fits(folder, Array(repeating: String(repeating: "n", count: 200), count: 5)))
  }

  // A folder of its own on the disk for one test, and the store writing in it; the caller removes the folder.
  private static func folder() throws -> (root: URL, store: FileStore) {
    let root = FileManager.default.temporaryDirectory
      .appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: false)
    return (root, FileStore.disk(at: root))
  }

  @Test("a file made earlier opens again cut back to the bytes held, and never past what it has")
  func reopen() throws {
    let (root, store) = try Self.folder()
    defer { try? FileManager.default.removeItem(at: root) }
    let made = try #require(store.file(["a"]))
    #expect(made.write(Data("123456".utf8)) && made.close())
    #expect(store.reopen(["a"], 7) == nil)
    let again = try #require(store.reopen(["a"], 4))
    #expect(again.write(Data("x".utf8)) && again.close())
    let read = try #require(store.read(["a"]))
    #expect(read.read(16) == Data("1234x".utf8))
    read.close()
  }

  @Test("a link put where a file was made is never followed, to write or to read")
  func reopenLink() throws {
    let (root, store) = try Self.folder()
    defer { try? FileManager.default.removeItem(at: root) }
    let outside = root.appending(path: "outside")
    let kept = Data("keep".utf8)
    try kept.write(to: outside)
    try FileManager.default.createSymbolicLink(at: root.appending(path: "l"), withDestinationURL: outside)
    #expect(store.reopen(["l"], 0) == nil && store.read(["l"]) == nil)
    #expect(try Data(contentsOf: outside) == kept)
  }

  @Test("nothing is replaced: a folder, a file or a link isn't made where something is, and what is there stays")
  func neverReplaced() throws {
    let (root, store) = try Self.folder()
    defer { try? FileManager.default.removeItem(at: root) }
    let made = try #require(store.file(["a"]))
    #expect(made.write(Data("kept".utf8)) && made.close())
    #expect(store.file(["a"]) == nil)
    #expect(!store.folder(["a"]))
    #expect(!store.link(["a"], "elsewhere"))
    #expect(try Data(contentsOf: root.appending(path: "a")) == Data("kept".utf8))
    #expect(store.folder(["f"]))
    #expect(!store.folder(["f"]))
    #expect(store.file(["f"]) == nil)
  }

  @Test("a file is made only in a folder made before it, never with the folders on its way")
  func noFoldersOnTheWay() throws {
    let (root, store) = try Self.folder()
    defer { try? FileManager.default.removeItem(at: root) }
    #expect(store.file(["f", "a"]) == nil)
    #expect(!store.folder(["f", "g"]))
    #expect(store.folder(["f"]))
    #expect(store.file(["f", "a"]) != nil)
  }

  @Test("every file and folder made is quarantined, as a download is")
  func quarantined() throws {
    let (root, store) = try Self.folder()
    defer { try? FileManager.default.removeItem(at: root) }
    #expect(store.folder(["f"]))
    let made = try #require(store.file(["f", "a"]))
    #expect(made.close())
    for name in ["f", "f/a"] {
      let values = try root.appending(path: name)
        .resourceValues(forKeys: [.quarantinePropertiesKey])
      let type = values.quarantineProperties?["LSQuarantineType"] as? String
      #expect(type == "LSQuarantineTypeOtherDownload")
    }
  }

  @Test("a file is left able to run only when it came so, never to be written by others, with the date it changed")
  func settled() throws {
    let (root, store) = try Self.folder()
    defer { try? FileManager.default.removeItem(at: root) }
    #expect(store.folder(["f"]))
    for name in ["tool", "note"] {
      let made = try #require(store.file(["f", name]))
      #expect(made.close())
    }
    #expect(store.settle(["f", "tool"], .file(size: 0, runs: true), 1_700_000_000))
    #expect(store.settle(["f", "note"], .file(size: 0, runs: false), 1_600_000_000))
    #expect(store.settle(["f"], .folder, 1_500_000_000))
    #expect(!store.settle(["missing"], .folder, 1_500_000_000))
    let expected: [(String, Int, TimeInterval)] = [
      ("f/tool", 0o755, 1_700_000_000), ("f/note", 0o644, 1_600_000_000), ("f", 0o755, 1_500_000_000),
    ]
    for (name, mode, changed) in expected {
      let path = root.appending(path: name)
        .path(percentEncoded: false)
      let attributes = try FileManager.default.attributesOfItem(atPath: path)
      #expect(attributes[.posixPermissions] as? Int == mode)
      #expect(attributes[.modificationDate] as? Date == Date(timeIntervalSince1970: changed))
    }
  }

  @Test("a link holds the path it came with, as it came, and throwing the transfer away leaves nothing")
  func linkAndDiscard() throws {
    let (root, store) = try Self.folder()
    defer { try? FileManager.default.removeItem(at: root) }
    #expect(store.link(["l"], "../outside/a"))
    let path = root.appending(path: "l")
      .path(percentEncoded: false)
    #expect(try FileManager.default.destinationOfSymbolicLink(atPath: path) == "../outside/a")
    store.discard()
    #expect(!FileManager.default.fileExists(atPath: root.path(percentEncoded: false)))
  }
}
