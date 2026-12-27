import EchoLink
import Foundation
import Testing

@testable import EchoMobile

@MainActor
struct MobileArrivalsTests {
  // A folder of its own on the disk for one test, removed by the caller, with where files are saved and arrive in it.
  private static func folders() -> (root: URL, saved: URL, arriving: URL) {
    let root = FileManager.default.temporaryDirectory
      .appending(path: UUID().uuidString, directoryHint: .isDirectory)
    return (
      root,
      root.appending(path: "Documents", directoryHint: .isDirectory),
      root.appending(path: "Arriving", directoryHint: .isDirectory)
    )
  }

  private static func exists(_ url: URL) -> Bool {
    FileManager.default.fileExists(atPath: url.path(percentEncoded: false))
  }

  @Test("the room left is read where files arrive, before anything arrives there")
  func roomRead() throws {
    let (root, saved, arriving) = Self.folders()
    defer { try? FileManager.default.removeItem(at: root) }
    let folder = MobileArrivals.disk(saving: saved, arrivingIn: arriving)
      .folder("Studio")
    let room = try #require(folder.room())
    #expect(room > 0)
    #expect(!Self.exists(saved))
  }

  @Test("each transfer arrives out of the saved folder, and a whole one is saved in the Mac's folder by its own name")
  func arrivesThenSaved() throws {
    let (root, saved, arriving) = Self.folders()
    defer { try? FileManager.default.removeItem(at: root) }
    let folder = MobileArrivals.disk(saving: saved, arrivingIn: arriving)
      .folder("Work/Home")
    let arrival = try #require(folder.arrival())
    let arrived = arrival.folder.path(percentEncoded: false)
    #expect(arrived.hasPrefix(arriving.path(percentEncoded: false)))
    let file = try #require(arrival.store.file(["notes.txt"]))
    #expect(file.write(Data("notes".utf8)) && file.close())
    let kept = folder.keep([arrival.folder.appending(path: "notes.txt")])
    #expect(kept.moved.map(\.lastPathComponent) == ["notes.txt"])
    #expect(kept.moved.first?.deletingLastPathComponent().lastPathComponent == "Work-Home")
    #expect(Self.exists(saved.appending(path: "Work-Home/notes.txt")))
  }

  @Test("a transfer thrown away and a visit cleared take what was still arriving, and never what was saved")
  func clearingKeepsSaved() throws {
    let (root, saved, arriving) = Self.folders()
    defer { try? FileManager.default.removeItem(at: root) }
    let folder = MobileArrivals.disk(saving: saved, arrivingIn: arriving)
      .folder("Studio")
    let whole = try #require(folder.arrival())
    let file = try #require(whole.store.file(["kept.txt"]))
    #expect(file.write(Data("kept".utf8)) && file.close())
    _ = folder.keep([whole.folder.appending(path: "kept.txt")])
    let cut = try #require(folder.arrival())
    let part = try #require(cut.store.file(["half.mov"]))
    #expect(part.write(Data(count: 10)) && part.close())
    cut.store.discard()
    #expect(!Self.exists(cut.folder))
    let other = try #require(folder.arrival())
    #expect(other.store.folder(["Waiting"]))
    folder.clear()
    #expect(!Self.exists(other.folder))
    #expect(Self.exists(saved.appending(path: "Studio/kept.txt")))
  }

  @Test("what was still arriving as Echo was stopped goes as the next launch begins, and what was saved stays")
  func leftoversGo() throws {
    let (root, saved, arriving) = Self.folders()
    defer { try? FileManager.default.removeItem(at: root) }
    let half = arriving.appending(path: "visit/transfer/half.mov")
    let kept = saved.appending(path: "Studio/kept.txt")
    for file in [half, kept] {
      try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
      try Data("a".utf8)
        .write(to: file)
    }
    let folder = MobileArrivals.disk(saving: saved, arrivingIn: arriving)
      .folder("Studio")
    #expect(!Self.exists(half))
    #expect(Self.exists(kept))
    let arrival = try #require(folder.arrival())
    #expect(Self.exists(arrival.folder))
  }

  @Test("nothing arrives anywhere for a front that refuses brought files")
  func refusing() {
    let folder = MobileArrivals.refusing.folder("Studio")
    #expect(folder.room() == nil)
    #expect(folder.arrival() == nil)
  }
}
