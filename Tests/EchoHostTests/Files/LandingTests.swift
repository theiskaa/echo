import EchoTestSupport
import Foundation
import Testing

@testable import EchoHost

struct LandingTests {
  // Three items dropped on a folder that has a `report.pdf`, one of them a folder, and what became of each.
  struct Dropped {
    var names = ["report.pdf", "Photos", "notes.txt"]
    var locked: Set<String> = []
    var moved: [String] = []
    var left: [String] = []
  }

  @Test(
    "a save into a folder says each name taken there, and, from the first item that can't be moved, those left",
    arguments: [
      Dropped(moved: ["report 2.pdf", "Photos", "notes.txt"]),
      Dropped(locked: ["report.pdf"], left: ["report.pdf", "Photos", "notes.txt"]),
      Dropped(locked: ["Photos"], moved: ["report 2.pdf"], left: ["Photos", "notes.txt"]),
      Dropped(locked: ["notes.txt"], moved: ["report 2.pdf", "Photos"], left: ["notes.txt"]),
      Dropped(names: ["notes.txt"], locked: ["notes.txt"], left: ["notes.txt"]),
    ]
  )
  func savedAndLeft(_ dropped: Dropped) throws {
    let disk = try KeptOnDisk()
    defer { disk.remove() }
    let desktop = disk.root.appending(path: "Desktop", directoryHint: .isDirectory)
    let photos = disk.kept.appending(path: "Photos", directoryHint: .isDirectory)
    for folder in [desktop, photos] {
      try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }
    for file in ["Desktop/report.pdf", "Kept/report.pdf", "Kept/Photos/1.jpg", "Kept/notes.txt"] {
      try Data(file.utf8)
        .write(to: disk.root.appending(path: file))
    }
    for name in dropped.locked {
      let item = disk.kept.appending(path: name)
      try FileManager.default.setAttributes([.immutable: true], ofItemAtPath: item.path(percentEncoded: false))
    }
    let saved = Self.landing(disk)
      .save(dropped.names.map { disk.kept.appending(path: $0) }, desktop)
    #expect(saved.moved == dropped.moved.map { desktop.appending(path: $0) })
    #expect(saved.left == dropped.left.map { disk.kept.appending(path: $0) })
    for item in saved.moved + saved.left {
      #expect(FileManager.default.fileExists(atPath: item.path(percentEncoded: false)))
    }
    #expect(try disk.bytes(at: desktop.appending(path: "report.pdf")) == Data("Desktop/report.pdf".utf8))
  }

  @Test("items a link holds together that can't be saved are left in the one folder made for them")
  func leftTogether() throws {
    let disk = try KeptOnDisk()
    defer { disk.remove() }
    try FileManager.default.createDirectory(at: disk.kept, withIntermediateDirectories: true)
    let note = disk.kept.appending(path: "notes.txt")
    let link = disk.kept.appending(path: "latest")
    try Data("n".utf8)
      .write(to: note)
    try FileManager.default.createSymbolicLink(
      atPath: link.path(percentEncoded: false),
      withDestinationPath: "notes.txt"
    )
    let saved = Self.landing(disk)
      .save([note, link], disk.root.appending(path: "Gone"))
    #expect(saved.moved.isEmpty)
    let folder = try #require(saved.left.first)
    #expect(saved.left.count == 1)
    #expect(try disk.bytes(at: folder.appending(path: "notes.txt")) == Data("n".utf8))
  }

  private static func landing(_ disk: KeptOnDisk) -> Landing {
    Landing.live(
      at: disk.arriving,
      holding: disk.root.appending(path: "Held"),
      keeping: disk.kept,
      sending: disk.root.appending(path: "Downloads/Echo")
    )
  }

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
