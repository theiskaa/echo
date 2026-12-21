import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost
@testable import EchoViewer

extension ViewerAndSharedMacTests {
  @Test(
    "two files and a folder the person asked for come without Bring to a device that saves them, whole, in the Mac's folder",
    .timeLimit(.minutes(1))
  )
  func askedFilesSaved() async throws {
    let root = FileManager.default.temporaryDirectory
      .appending(path: UUID().uuidString, directoryHint: .isDirectory)
    defer { try? FileManager.default.removeItem(at: root) }
    let saved = root.appending(path: "Documents/Studio", directoryHint: .isDirectory)
    let arriving = root.appending(path: "Arriving", directoryHint: .isDirectory)
    let (viewer, host, close) = Link.memoryPair(viewer: KeyHash.sample("viewer"), host: KeyHash.sample("host"))
    let frames = Frames()
    let copiedThere = FileTree([
      "/d": .folder,
      "/d/report.pdf": .file(Data("%PDF".utf8), runs: false),
      "/d/movie.mov": .file(.noise(200_000), runs: false),
      "/d/notes": .folder,
      "/d/notes/a.txt": .file(.prose(40_000), runs: false),
    ])
    let copy = ["/d/report.pdf", "/d/movie.mov", "/d/notes"].map { URL(filePath: $0) }
    let copies = Mutex<[ClipboardCopy]>([.files(copy)])
    let pasted = Recorder<ClipboardFiles>()
    let reports = Told<FetchReport?>()
    let folder = ArrivalFolder.disk(at: arriving, keep: { SavedFolder.save($0, in: saved) })
    let bringing = Bringing(folder: folder, alone: .picture) { files, _, _ in
      pasted.record(files)
      return .placed
    }
    let fetches = Fetches(bringing: bringing, pause: ManualClock.never, elapsed: { .zero }, report: reports.record)
    let session = ViewerSession.sample(seal: seal, fetches: fetches)
    let posting = Posting.still(copying: { copies.withLock { $0.popLast() } })
    async let shared: Void? = try? HostSession.run(
      host,
      capturing: frames.capturing,
      posting: posting,
      files: copiedThere.source,
      paceWait: { _ in }
    )
    async let watching: Void? = try? session.run(viewer, name: "work")
    frames.send(1)
    await eventually { frames.acknowledged() >= 1 }
    fetches.letGo(since: 0, asked: true)
    session.send(.letGo(LetGo()))
    await reports.until {
      if case .saved = reports.last??.stage { true } else { false }
    }
    let items: [URL]? = if case .saved(let items, _, _) = reports.last??.stage { items } else { nil }
    #expect(items?.map(\.lastPathComponent) == ["report.pdf", "movie.mov", "notes"])
    #expect(try OnDisk.files(under: saved) == ["movie.mov", "notes/a.txt", "report.pdf"])
    #expect((try? Data(contentsOf: saved.appending(path: "movie.mov"))) == .noise(200_000))
    #expect((try? Data(contentsOf: saved.appending(path: "notes/a.txt"))) == .prose(40_000))
    #expect(try OnDisk.everything(under: arriving).isEmpty)
    #expect(pasted.all.isEmpty)
    #expect(!reports.all.contains { $0?.stage == .asking })
    close()
    _ = await shared
    _ = await watching
  }
}
