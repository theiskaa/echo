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

  @Test("a Files picker that failed hands over nothing, so the card says the files couldn't be read")
  @MainActor
  func failedPickerSaysSo() async throws {
    let failed = PickedCopy.dropped(from: .failure(CocoaError(.fileReadUnknown)))
    guard case .promised(let name, let count, let handOver) = failed
    else {
      Issue.record("a failed picker gave nothing to show")
      return
    }
    #expect(name == MobileWords.pickedFiles)
    #expect(count == 1)
    #expect(await handOver() == nil)
    #expect(PickedCopy.dropped(from: .success([])) == nil)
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
