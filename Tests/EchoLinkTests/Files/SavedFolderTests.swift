import Foundation
import Synchronization
import System
import Testing

@testable import EchoLink

struct SavedFolderTests {
  // The names a move was asked to take, in order.
  private final class Tried: Sendable {
    let names = Mutex<[String]>([])
  }

  // A folder of its own on the disk for one test, with where things arrive and where they are saved inside it; the
  // caller removes it.
  private static func places() throws -> (root: URL, arrived: URL, saved: URL) {
    let root = FileManager.default.temporaryDirectory
      .appending(path: UUID().uuidString, directoryHint: .isDirectory)
    let arrived = root.appending(path: "arrived", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: arrived, withIntermediateDirectories: true)
    return (root, arrived, root.appending(path: "Documents/Studio", directoryHint: .isDirectory))
  }

  private static func file(_ url: URL, _ text: String) throws {
    try Data(text.utf8)
      .write(to: url, options: .withoutOverwriting)
  }

  private static func text(_ url: URL) -> String? {
    guard let data = try? Data(contentsOf: url) else {
      return nil
    }
    return String(decoding: data, as: UTF8.self)
  }

  private static func names(in folder: URL) -> [String] {
    let names = try? FileManager.default.contentsOfDirectory(atPath: folder.path(percentEncoded: false))
    return names?.sorted() ?? []
  }

  // The system's own moves, with something done first, just before each one, given the name it will take.
  private static func racing(_ first: @escaping @Sendable (_ target: String) -> Void) -> ExclusiveMove {
    ExclusiveMove(
      move: { name, source, target, folder in
        first(target)
        return ExclusiveMove.live.move(name, source, target, folder)
      },
      place: ExclusiveMove.live.place
    )
  }

  // Moves that answer each try as told, counting the tries and the names tried, and moving nothing.
  private static func answering(_ outcome: ExclusiveMove.Outcome, tried: Tried) -> ExclusiveMove {
    ExclusiveMove(
      move: { _, _, target, _ in
        tried.names.withLock { $0.append(target) }
        return outcome
      },
      place: ExclusiveMove.live.place
    )
  }

  @Test("a name is plain only when it isn't empty, a dot or two, and holds no slash")
  func plainNames() {
    #expect(SavedFolder.isPlain("report.pdf"))
    #expect(SavedFolder.isPlain(".zshrc"))
    #expect(SavedFolder.isPlain("..."))
    #expect(!SavedFolder.isPlain(""))
    #expect(!SavedFolder.isPlain("."))
    #expect(!SavedFolder.isPlain(".."))
    #expect(!SavedFolder.isPlain("a/b"))
    #expect(!SavedFolder.isPlain("../Library"))
    #expect(!SavedFolder.isPlain("/"))
  }

  @Test("a Mac's folder is named as the Mac, its slashes and colons made dashes, and never a dot or two or hidden")
  func macFolderNames() {
    #expect(SavedFolder.named("Studio") == "Studio")
    #expect(SavedFolder.named("Isa's MacBook Pro") == "Isa's MacBook Pro")
    #expect(SavedFolder.named("Work/Home") == "Work-Home")
    #expect(SavedFolder.named("a:b") == "a-b")
    #expect(SavedFolder.named("../../Library") == "-..-Library")
    #expect(SavedFolder.named("..") == "Mac")
    #expect(SavedFolder.named(".hidden") == "hidden")
    #expect(SavedFolder.named("  ") == "Mac")
    #expect(SavedFolder.named("") == "Mac")
    #expect(SavedFolder.named(". ..") == "Mac")
    #expect(SavedFolder.named(" . .Studio ") == "Studio")
    #expect(SavedFolder.named("a/\u{301}b") == "a-\u{301}b")
    #expect(SavedFolder.named(String(repeating: "a", count: 254) + " é") == String(repeating: "a", count: 254))
    for name in ["Studio", "Work/Home", "..", ".", "/", "../x", ".hidden", "", ". ..", "/\u{301}", "\u{0}.."] {
      #expect(SavedFolder.isPlain(SavedFolder.named(name)), "\(name)")
    }
  }

  @Test("two files and a folder are saved in the Mac's folder whole, under their own names, and nothing is left behind")
  func savesItems() throws {
    let (root, arrived, saved) = try Self.places()
    defer { try? FileManager.default.removeItem(at: root) }
    try Self.file(arrived.appending(path: "a.txt"), "a")
    try Self.file(arrived.appending(path: "b.pdf"), "b")
    let folder = arrived.appending(path: "Photos", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
    try Self.file(folder.appending(path: "one.heic"), "1")
    let items = ["a.txt", "b.pdf", "Photos"].map { arrived.appending(path: $0) }
    let now = SavedFolder.save(items, in: saved)
    #expect(now.moved.map(\.lastPathComponent) == ["a.txt", "b.pdf", "Photos"])
    #expect(now.moved.allSatisfy { $0.deletingLastPathComponent().lastPathComponent == "Studio" })
    #expect(Self.text(saved.appending(path: "a.txt")) == "a")
    #expect(Self.text(saved.appending(path: "Photos/one.heic")) == "1")
    #expect(Self.names(in: arrived).isEmpty)
  }

  @Test("a name taken in the Mac's folder gets a free one beside it, and what was there is never touched")
  func freeNames() throws {
    let (root, arrived, saved) = try Self.places()
    defer { try? FileManager.default.removeItem(at: root) }
    try FileManager.default.createDirectory(at: saved, withIntermediateDirectories: true)
    try Self.file(saved.appending(path: "a.txt"), "before")
    try Self.file(saved.appending(path: "a 2.txt"), "before too")
    try FileManager.default.createDirectory(at: saved.appending(path: "Photos"), withIntermediateDirectories: false)
    try Self.file(arrived.appending(path: "a.txt"), "new")
    try FileManager.default.createDirectory(at: arrived.appending(path: "Photos"), withIntermediateDirectories: false)
    let now = SavedFolder.save([arrived.appending(path: "a.txt"), arrived.appending(path: "Photos")], in: saved)
    #expect(now.moved.map(\.lastPathComponent) == ["a 3.txt", "Photos 2"])
    #expect(Self.text(saved.appending(path: "a.txt")) == "before")
    #expect(Self.text(saved.appending(path: "a 2.txt")) == "before too")
    #expect(Self.text(saved.appending(path: "a 3.txt")) == "new")
    #expect(Self.names(in: saved) == ["Photos", "Photos 2", "a 2.txt", "a 3.txt", "a.txt"])
  }

  @Test("a link left where a name would go counts as taken, even one that leads nowhere, and is never written through")
  func linksTaken() throws {
    let (root, arrived, saved) = try Self.places()
    defer { try? FileManager.default.removeItem(at: root) }
    try FileManager.default.createDirectory(at: saved, withIntermediateDirectories: true)
    let nowhere = root.appending(path: "nowhere.txt")
    try FileManager.default.createSymbolicLink(at: saved.appending(path: "a.txt"), withDestinationURL: nowhere)
    try Self.file(arrived.appending(path: "a.txt"), "new")
    let now = SavedFolder.save([arrived.appending(path: "a.txt")], in: saved)
    #expect(now.moved.map(\.lastPathComponent) == ["a 2.txt"])
    #expect(!FileManager.default.fileExists(atPath: nowhere.path(percentEncoded: false)))
  }

  @Test("an item whose name could reach outside the Mac's folder stays where it arrived, and nothing moves")
  func unplainStays() throws {
    let (root, arrived, saved) = try Self.places()
    defer { try? FileManager.default.removeItem(at: root) }
    let up = arrived.appending(path: "..")
    #expect(SavedFolder.save([up], in: saved) == KeptItems(moved: [], left: [up]))
    #expect(FileManager.default.fileExists(atPath: arrived.path(percentEncoded: false)))
    #expect(Self.names(in: saved).isEmpty)
  }

  @Test("a Mac's folder that is a link, or a file, is never written through: everything stays where it arrived")
  func folderMustBeAFolder() throws {
    let (root, arrived, saved) = try Self.places()
    defer { try? FileManager.default.removeItem(at: root) }
    let elsewhere = root.appending(path: "elsewhere", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: elsewhere, withIntermediateDirectories: false)
    try FileManager.default.createDirectory(
      at: saved.deletingLastPathComponent(),
      withIntermediateDirectories: true
    )
    try FileManager.default.createSymbolicLink(at: saved, withDestinationURL: elsewhere)
    let item = arrived.appending(path: "a.txt")
    try Self.file(item, "a")
    #expect(SavedFolder.save([item], in: saved) == KeptItems(moved: [], left: [item]))
    #expect(Self.names(in: elsewhere).isEmpty)
    let file = root.appending(path: "Documents/Plain", directoryHint: .isDirectory)
    try Self.file(root.appending(path: "Documents/Plain"), "a file")
    #expect(SavedFolder.save([item], in: file) == KeptItems(moved: [], left: [item]))
    #expect(Self.text(item) == "a")
  }

  @Test("a name another writer takes between the choice and the move is passed over for the next, and theirs is kept")
  func nameTakenMeanwhile() throws {
    let (root, arrived, saved) = try Self.places()
    defer { try? FileManager.default.removeItem(at: root) }
    try Self.file(arrived.appending(path: "a.txt"), "new")
    let racing = Self.racing { target in
      if target == "a.txt" {
        try? Self.file(saved.appending(path: "a.txt"), "theirs")
      }
    }
    let now = SavedFolder.save([arrived.appending(path: "a.txt")], in: saved, moving: racing)
    #expect(now.moved.map(\.lastPathComponent) == ["a 2.txt"])
    #expect(now.moved.map(Self.text) == ["new"])
    #expect(Self.text(saved.appending(path: "a.txt")) == "theirs")
    #expect(Self.names(in: saved) == ["a 2.txt", "a.txt"])
    #expect(Self.names(in: arrived).isEmpty)
  }

  @Test("a link made at the name between the choice and the move stays a link, and where it leads is never written")
  func linkMadeMeanwhile() throws {
    let (root, arrived, saved) = try Self.places()
    defer { try? FileManager.default.removeItem(at: root) }
    let outside = root.appending(path: "outside.txt")
    try Self.file(outside, "outside")
    try Self.file(arrived.appending(path: "a.txt"), "new")
    let link = saved.appending(path: "a.txt")
    let racing = Self.racing { target in
      if target == "a.txt" {
        try? FileManager.default.createSymbolicLink(at: link, withDestinationURL: outside)
      }
    }
    let now = SavedFolder.save([arrived.appending(path: "a.txt")], in: saved, moving: racing)
    #expect(now.moved.map(\.lastPathComponent) == ["a 2.txt"])
    #expect(now.moved.map(Self.text) == ["new"])
    #expect(Self.text(outside) == "outside")
    let leads = try FileManager.default.destinationOfSymbolicLink(atPath: link.path(percentEncoded: false))
    #expect(leads == outside.path(percentEncoded: false))
  }

  @Test("a Mac's folder swapped for a link once held takes every move itself, and says where they really are")
  func folderSwappedMeanwhile() throws {
    let (root, arrived, saved) = try Self.places()
    defer { try? FileManager.default.removeItem(at: root) }
    let elsewhere = root.appending(path: "elsewhere", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: elsewhere, withIntermediateDirectories: false)
    try Self.file(elsewhere.appending(path: "a.txt"), "not ours")
    let aside = root.appending(path: "Documents/Aside", directoryHint: .isDirectory)
    try Self.file(arrived.appending(path: "a.txt"), "a")
    try Self.file(arrived.appending(path: "b.txt"), "b")
    let racing = Self.racing { target in
      if target == "a.txt" {
        try? FileManager.default.moveItem(at: saved, to: aside)
        try? FileManager.default.createSymbolicLink(at: saved, withDestinationURL: elsewhere)
      }
    }
    let now = SavedFolder.save(["a.txt", "b.txt"].map { arrived.appending(path: $0) }, in: saved, moving: racing)
    #expect(Self.names(in: elsewhere) == ["a.txt"])
    #expect(Self.names(in: aside) == ["a.txt", "b.txt"])
    #expect(now.moved.map(Self.text) == ["a", "b"])
    #expect(now.moved.map { $0.deletingLastPathComponent().lastPathComponent } == ["Aside", "Aside"])
  }

  @Test("a name taken, then the Mac's folder swapped for a link, still moves into the folder held, never reopened")
  func heldThroughRetries() throws {
    let (root, arrived, saved) = try Self.places()
    defer { try? FileManager.default.removeItem(at: root) }
    let elsewhere = root.appending(path: "elsewhere", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: elsewhere, withIntermediateDirectories: false)
    let aside = root.appending(path: "Documents/Aside", directoryHint: .isDirectory)
    try Self.file(arrived.appending(path: "a.txt"), "a")
    let racing = Self.racing { target in
      if target == "a.txt" {
        try? Self.file(saved.appending(path: "a.txt"), "theirs")
        try? FileManager.default.moveItem(at: saved, to: aside)
        try? FileManager.default.createSymbolicLink(at: saved, withDestinationURL: elsewhere)
      }
    }
    let now = SavedFolder.save([arrived.appending(path: "a.txt")], in: saved, moving: racing)
    #expect(Self.names(in: elsewhere).isEmpty)
    #expect(Self.names(in: aside) == ["a 2.txt", "a.txt"])
    #expect(now.moved.map(Self.text) == ["a"])
  }

  @Test("a move that fails is never tried again under another name, and the item stays where it arrived")
  func failedNotRetried() throws {
    let (root, arrived, saved) = try Self.places()
    defer { try? FileManager.default.removeItem(at: root) }
    let item = arrived.appending(path: "a.txt")
    try Self.file(item, "a")
    let tried = Tried()
    let now = SavedFolder.save([item], in: saved, moving: Self.answering(.failed, tried: tried))
    #expect(now == KeptItems(moved: [], left: [item]))
    #expect(tried.names.withLock { $0 } == ["a.txt"])
    #expect(Self.text(item) == "a")
    #expect(Self.names(in: saved).isEmpty)
  }

  @Test("a name taken every time is tried as far as the numbers go, then the item is reported as not saved")
  func takenToTheEnd() throws {
    let (root, arrived, saved) = try Self.places()
    defer { try? FileManager.default.removeItem(at: root) }
    let item = arrived.appending(path: "a.txt")
    try Self.file(item, "a")
    let tried = Tried()
    let now = SavedFolder.save([item], in: saved, moving: Self.answering(.taken, tried: tried))
    #expect(now == KeptItems(moved: [], left: [item]))
    let names = tried.names.withLock { $0 }
    #expect(names.count == FreeName.most)
    #expect(names.first == "a.txt")
    #expect(names.last == FreeName.numbered("a.txt", FreeName.most))
    #expect(Self.text(item) == "a")
  }

  @Test("items moved into a folder whose place can't be told for sure are reported neither at a place nor left")
  func placeUnknown() throws {
    let (root, arrived, saved) = try Self.places()
    defer { try? FileManager.default.removeItem(at: root) }
    let item = arrived.appending(path: "a.txt")
    let stuck = arrived.appending(path: "b.txt")
    try Self.file(item, "a")
    try Self.file(stuck, "b")
    let unplaced = ExclusiveMove(
      move: { name, from, to, into in
        name == "b.txt" ? .failed : ExclusiveMove.live.move(name, from, to, into)
      },
      place: { _ in nil }
    )
    #expect(SavedFolder.save([item, stuck], in: saved, moving: unplaced) == KeptItems(moved: [], left: [stuck]))
  }
}
