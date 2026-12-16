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
  // Every file under a folder, by its path inside it; none when it isn't there.
  private static func files(under folder: URL) -> [String] {
    let paths = (try? FileManager.default.subpathsOfDirectory(atPath: folder.path(percentEncoded: false))) ?? []
    return paths.filter { path in
      let item = folder.appending(path: path)
        .path(percentEncoded: false)
      return (try? FileManager.default.attributesOfItem(atPath: item))?[.type] as? FileAttributeType == .typeRegular
    }
    .sorted()
  }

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
    let acknowledged = Mutex(0)
    let frames = FrameQueue<EncodedFrame>(startsAfresh: { _ in false })
    let (notices, notify) = AsyncStream<Notice>.makeStream()
    let capturing = Capturing(
      displays: { Displays(firstOf: []) },
      start: { StreamStarted(generation: 1, display: $0.display, width: $0.width, height: $0.height) },
      acknowledged: { _, _ in acknowledged.withLock { $0 += 1 } },
      probed: { _, _, _ in },
      dropped: { _ in },
      blocked: { _ in },
      sideSent: { _, _ in },
      keyFrame: { _ in },
      finish: {
        frames.finish()
        notify.finish()
      },
      frames: frames,
      notices: notices,
      displayChanges: AsyncStream { $0.finish() }
    )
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
    let session = ViewerSession(
      identity: Identity.sample("Home"),
      name: "Home",
      store: PairedMacsStore(keeping: .unsaved(), seal: seal),
      clock: ManualClock(),
      copied: { _ in },
      offered: { fetches.offer($0, from: $1, writes: true) },
      fetches: fetches,
      dial: { _, _, _, _, _ async throws(LinkError) in throw .closed },
      awake: .activities,
      report: { _ in }
    )
    let (locks, report) = AsyncStream<Bool>.makeStream()
    let posting = Posting(
      post: { _ in },
      show: { _ in },
      mayControl: { true },
      point: { _, _ in nil },
      drop: { _, _ in false },
      copied: { copies.withLock { $0.popLast() } },
      again: {},
      copy: { _ in false },
      drags: .still,
      locks: locks,
      finish: { report.finish() }
    )
    async let shared: Void? = try? HostSession.run(
      host,
      capturing: capturing,
      posting: posting,
      mayControl: true,
      pause: ManualClock.never,
      ended: AsyncStream { _ in },
      told: { _ in },
      files: copiedThere.source,
      paceWait: { _ in }
    )
    async let watching: Link?? = try? session.run(viewer, name: "work")
    frames.put(
      EncodedFrame(
        id: 1,
        generation: 1,
        qp: 30,
        isKey: true,
        isSharpening: false,
        parameterSets: [],
        units: Data([0, 0, 0, 1, 2]),
        capturedAt: 1,
        encodedAt: 2
      )
    )
    await eventually { acknowledged.withLock { $0 } >= 1 }
    fetches.letGo(since: 0, asked: true)
    session.send(.letGo(LetGo()))
    await reports.until {
      if case .saved = reports.last??.stage { true } else { false }
    }
    let items: [URL]? = if case .saved(let items) = reports.last??.stage { items } else { nil }
    #expect(items?.map(\.lastPathComponent) == ["report.pdf", "movie.mov", "notes"])
    #expect(Self.files(under: saved) == ["movie.mov", "notes/a.txt", "report.pdf"])
    #expect((try? Data(contentsOf: saved.appending(path: "movie.mov"))) == .noise(200_000))
    #expect((try? Data(contentsOf: saved.appending(path: "notes/a.txt"))) == .prose(40_000))
    #expect(Self.files(under: arriving).isEmpty)
    #expect(pasted.all.isEmpty)
    #expect(!reports.all.contains { $0?.stage == .asking })
    close()
    _ = await shared
    _ = await watching
  }
}
