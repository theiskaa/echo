import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoViewer

// Files fetched into a real folder and kept as a Mac keeps them: what is handed over must outlast the visit's folder.
extension FetchesTests {
  private static let three = FileTree([
    "/d": .folder,
    "/d/a.txt": .file(Data("a".utf8), runs: false),
    "/d/b.txt": .file(Data("b".utf8), runs: false),
    "/d/c.txt": .file(Data("c".utf8), runs: false),
  ])
  private static let items = ["/d/a.txt", "/d/b.txt", "/d/c.txt"].map { URL(filePath: $0) }

  // Fetches the three items into `fake`'s folder on the disk, then throws away the visit's folder, as a visit ending
  // does: how the other Mac heard it ended, and how it ended here.
  private func fetchThree(into fake: FakeBringing) async throws -> (told: FileEnd, here: FileEnd?) {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let reports = Told<FetchReport?>()
    let fetches = Fetches(bringing: fake.bringing, pause: ManualClock.never, elapsed: { .zero }, report: reports.record)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let session = fetches.begin()
    // Cancelled and waited for as the test ends, however it ends, once the link is closed.
    async let _: Void = fetches.serve(viewer, as: session)
    defer { close() }
    let offered = try SideStream<FileMessage>.offered(1, files: Self.items, from: Self.three.source)
    fetches.letGo(since: 0)
    fetches.offer(offered, from: session, writes: true)
    let stream = try #require(await streams.next())
    let told = try await stream.sendFiles(Self.items, from: Self.three.source, as: offered)
    await reports.until { Self.ended(reports) != nil }
    fake.folder.clear()
    return (told, Self.ended(reports))
  }

  // Every file offered to the clipboard.
  private static func copied(by fake: FakeBringing) -> [URL] {
    fake.copied.all.flatMap { copy -> [URL] in
      guard case .files(let files) = copy.files else {
        return []
      }
      return files
    }
  }

  // Every file offered to the clipboard or shown in Finder.
  private static func handedOver(by fake: FakeBringing) -> [URL] {
    copied(by: fake) + fake.revealed.all.flatMap { $0 }
  }

  @Test("files put on the clipboard, or shown when a copy was made here since, are still there once the visit ends")
  func handedOverOutlastsVisit() async throws {
    for takes in [true, false] {
      let disk = try KeptOnDisk()
      defer { disk.remove() }
      let fake = FakeBringing(onDisk: disk)
      fake.takes.withLock { $0 = takes }
      let (told, _) = try await fetchThree(into: fake)
      #expect(told == .landed(FileLanding(outcome: takes ? .onClipboard : .shown, name: "a.txt")))
      let handed = takes ? Self.copied(by: fake) : fake.revealed.all.flatMap { $0 }
      #expect(handed.map(\.lastPathComponent) == ["a.txt", "b.txt", "c.txt"])
      #expect(handed.allSatisfy(disk.holds))
    }
  }

  @Test("files that couldn't be kept are never put on the clipboard or shown, and both Macs hear they weren't written")
  func noneKept() async throws {
    let disk = try KeptOnDisk(keptBlocked: true)
    defer { disk.remove() }
    let fake = FakeBringing(onDisk: disk)
    let (told, here) = try await fetchThree(into: fake)
    let handed = Self.handedOver(by: fake)
    withKnownIssue("a keep that fails hands over where the files arrived") {
      #expect(told == .failed(.couldntWrite))
      #expect(here == .failed(.couldntWrite))
      #expect(handed.isEmpty)
      #expect(handed.allSatisfy(disk.holds))
    }
  }

  @Test("one of three items that couldn't be kept hands none of them over, and the two kept stay in the kept folder")
  func oneOfThreeLeft() async throws {
    let disk = try KeptOnDisk(locking: ["b.txt"])
    defer { disk.remove() }
    let fake = FakeBringing(onDisk: disk)
    let (told, here) = try await fetchThree(into: fake)
    withKnownIssue("a keep that fails hands over where the files arrived") {
      #expect(told == .failed(.couldntWrite))
      #expect(here == .failed(.couldntWrite))
      #expect(Self.handedOver(by: fake).isEmpty)
    }
    #expect(try disk.keptNames() == ["a.txt", "c.txt"])
  }
}
