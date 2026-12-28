import EchoFront
import Foundation
import Testing

@testable import EchoMobile

struct PickedCopyTests {
  @Test("two photos of one name picked together both come over, each under its own name")
  func sameNamesBothCome() async throws {
    let root = try Self.folder()
    defer { try? FileManager.default.removeItem(at: root) }
    let first = try Self.file("IMG_0001.JPG", in: root.appending(path: "first"))
    let second = try Self.file("IMG_0001.JPG", in: root.appending(path: "second"))
    let handed = try #require(await PickedCopy.handed([first, second]))
    defer { try? FileManager.default.removeItem(at: handed.folder) }
    #expect(handed.files.count == 2)
    #expect(handed.missed == .zero)
    #expect(handed.files.allSatisfy { $0.lastPathComponent == "IMG_0001.JPG" })
  }

  @Test("files picked are copied into this launch's folder, and what an earlier launch left there goes as one begins")
  func picksSweptWithTheLaunch() throws {
    let made = try #require(PickedCopy.folder())
    defer { try? FileManager.default.removeItem(at: made) }
    #expect(made.path.hasPrefix(LaunchFolder.current.path))
    let base = try Self.folder()
    defer { try? FileManager.default.removeItem(at: base) }
    let earlier = try Self.file("movie.mov", in: base.appending(path: "1", directoryHint: .isDirectory))
    let this = LaunchFolder.swept(in: base)
    #expect(!FileManager.default.fileExists(atPath: earlier.path))
    #expect(this.deletingLastPathComponent().standardizedFileURL == base.standardizedFileURL)
  }

  @Test("a photo the picker couldn't copy leaves no folder of Echo's behind")
  func failedPhotoLeavesNothing() throws {
    let root = try Self.folder()
    defer { try? FileManager.default.removeItem(at: root) }
    let made = root.appending(path: "made", directoryHint: .isDirectory)
    #expect(throws: (any Error).self) {
      try PickedPhoto.copied(root.appending(path: "gone.mov")) {
        (try? FileManager.default.createDirectory(at: made, withIntermediateDirectories: true)) == nil ? nil : made
      }
    }
    #expect(!FileManager.default.fileExists(atPath: made.path))
  }

  @Test("files picked for a visit that ended meanwhile are not copied")
  @MainActor
  func endedVisitCopiesNothing() async throws {
    let root = try Self.folder()
    defer { try? FileManager.default.removeItem(at: root) }
    let picked = try Self.file("report.pdf", in: root)
    let copy = Task { await PickedCopy.lent([picked]) }
    copy.cancel()
    let copied = await copy.value
    if let copied {
      try? FileManager.default.removeItem(at: copied.folder)
    }
    #expect(copied == nil)
  }

  @Test(
    "a visit that ends while a picked file still waits for its app to write it stops waiting",
    .timeLimit(.minutes(1))
  )
  func endedVisitStopsWaiting() async throws {
    let root = try Self.folder()
    defer { try? FileManager.default.removeItem(at: root) }
    let (asked, ask) = AsyncStream.makeStream(of: Void.self)
    let writer = UnsavedFile(try Self.file("report", in: root), neverSaves: { ask.yield() })
    NSFileCoordinator.addFilePresenter(writer)
    defer { NSFileCoordinator.removeFilePresenter(writer) }
    let copy = Task { await PickedCopy.lent([writer.file]) }
    await asked.first { true }
    copy.cancel()
    #expect(await copy.value == nil)
  }

  @Test("a file its app is still writing is copied once it is whole, picked by itself or inside a folder")
  func copiedOnceWritten() async throws {
    let root = try Self.folder()
    defer { try? FileManager.default.removeItem(at: root) }
    let folder = root.appending(path: "folder", directoryHint: .isDirectory)
    let writers = [try Self.file("report", in: root), try Self.file("notes", in: folder)]
      .map { UnsavedFile($0) }
    writers.forEach(NSFileCoordinator.addFilePresenter)
    defer { writers.forEach(NSFileCoordinator.removeFilePresenter) }
    let copied = try #require(await PickedCopy.lent([writers[0].file, folder]))
    defer { try? FileManager.default.removeItem(at: copied.folder) }
    #expect(try Data(contentsOf: copied.files[0]) == UnsavedFile.whole)
    #expect(try Data(contentsOf: copied.files[1].appending(path: "notes")) == UnsavedFile.whole)
  }

  @Test("a Files picker that picked nothing gives nothing")
  @MainActor
  func nothingPickedGivesNothing() {
    #expect(PickedCopy.dropped([]) == nil)
  }

  // A new folder for the test's files.
  private static func folder() throws -> URL {
    let folder = FileManager.default.temporaryDirectory
      .appending(path: UUID().uuidString, directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    return folder
  }

  // A small file named `name` in `folder`, made with it.
  private static func file(_ name: String, in folder: URL) throws -> URL {
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let file = folder.appending(path: name)
    try Data(name.utf8)
      .write(to: file)
    return file
  }
}
