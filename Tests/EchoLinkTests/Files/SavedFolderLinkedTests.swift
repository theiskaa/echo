import Foundation
import Testing

@testable import EchoLink

// Items saved together whose links name one another at the top.
struct SavedFolderLinkedTests {
  // A folder of its own on the disk for one test, with where things arrive and where they are saved inside it, an
  // older `Assets` already saved there; the caller removes it.
  private static func places() throws -> (root: URL, arrived: URL, saved: URL) {
    let root = FileManager.default.temporaryDirectory
      .appending(path: UUID().uuidString, directoryHint: .isDirectory)
    let arrived = root.appending(path: "arrived", directoryHint: .isDirectory)
    let saved = root.appending(path: "Downloads/Echo", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: arrived, withIntermediateDirectories: true)
    try FileManager.default.createDirectory(
      at: saved.appending(path: "Assets", directoryHint: .isDirectory),
      withIntermediateDirectories: true
    )
    try Data("older".utf8)
      .write(to: saved.appending(path: "Assets/logo.txt"))
    return (root, arrived, saved)
  }

  // A folder that arrived at `url`, holding `logo.txt` with `text`, and a link in `sub` to `target`, when given.
  private static func folder(_ url: URL, _ text: String, linking target: String? = nil) throws {
    let sub = url.appending(path: "sub", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: sub, withIntermediateDirectories: true)
    try Data(text.utf8)
      .write(to: url.appending(path: "logo.txt"))
    if let target {
      let media = sub.appending(path: "media")
      try FileManager.default.createSymbolicLink(atPath: media.path(percentEncoded: false), withDestinationPath: target)
    }
  }

  private static func text(_ url: URL) -> String? {
    guard let data = try? Data(contentsOf: url) else {
      return nil
    }
    return String(decoding: data, as: UTF8.self)
  }

  @Test("a link that names another item at the top still reaches it once saved beside a folder of that name")
  func siblingKept() throws {
    let (root, arrived, saved) = try Self.places()
    defer { try? FileManager.default.removeItem(at: root) }
    try Self.folder(arrived.appending(path: "Project"), "project", linking: "../../Assets")
    try Self.folder(arrived.appending(path: "Assets"), "newer")
    let now = SavedFolder.save(["Project", "Assets"].map { arrived.appending(path: $0) }, in: saved)
    #expect(now.left.isEmpty)
    let project = try #require(now.moved.first)
    let linked = Self.text(project.appending(path: "Project/sub/media/logo.txt"))
    #expect(linked == "newer")
    #expect(Self.text(saved.appending(path: "Assets/logo.txt")) == "older")
  }

  @Test("a link back to its own folder by name still reaches it once that folder is saved under another name")
  func ownNameKept() throws {
    let (root, arrived, saved) = try Self.places()
    defer { try? FileManager.default.removeItem(at: root) }
    try Self.folder(arrived.appending(path: "Assets"), "newer", linking: "../../Assets")
    let now = SavedFolder.save([arrived.appending(path: "Assets")], in: saved)
    let assets = try #require(now.moved.first)
    #expect(Self.text(assets.appending(path: "Assets/sub/media/logo.txt")) == "newer")
  }

  @Test("items whose links stay inside them are saved as they are, under free names")
  func insideAsIs() throws {
    let (root, arrived, saved) = try Self.places()
    defer { try? FileManager.default.removeItem(at: root) }
    try Self.folder(arrived.appending(path: "Assets"), "newer", linking: "..")
    let now = SavedFolder.save([arrived.appending(path: "Assets")], in: saved)
    #expect(now.moved.map(\.lastPathComponent) == ["Assets 2"])
  }

  @Test("a link points through the top by name when it climbs to it and names what is there")
  func throughTop() {
    #expect(SavedFolder.namesTop("../Assets", depth: 1))
    #expect(SavedFolder.namesTop("../../Project/a", depth: 2))
    #expect(SavedFolder.namesTop("Assets/x", depth: 0))
    #expect(SavedFolder.namesTop("../../..", depth: 2))
    #expect(!SavedFolder.namesTop("../a", depth: 2))
    #expect(!SavedFolder.namesTop("./b/../c", depth: 1))
    #expect(!SavedFolder.namesTop("/etc/hosts", depth: 1))
  }
}
