import EchoFront
import EchoLink
import EchoTestSupport
import EchoUI
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoMobile

/// Files copied on the Mac, brought to this device on the disk: they wait for Bring, arrive out of the Files app's
/// sight, and once whole are saved in the Mac's folder; what is refused or cancelled leaves nothing behind.
extension StageFilesTests {
  // Two files and a folder, as the Mac copied them.
  private static let copied = FileTree([
    "/d": .folder,
    "/d/a.txt": .file(Data("a".utf8), runs: false),
    "/d/b.pdf": .file(Data("%PDF".utf8), runs: false),
    "/d/Photos": .folder,
    "/d/Photos/one.heic": .file(.noise(3_000), runs: false),
  ])
  private static let items = ["/d/a.txt", "/d/b.pdf", "/d/Photos"].map { URL(filePath: $0) }

  // A folder of its own on the disk for one test, removed by the caller, with brought files arriving and saved in it.
  private static func folders() -> (root: URL, arrivals: MobileArrivals) {
    let root = FileManager.default.temporaryDirectory
      .appending(path: UUID().uuidString, directoryHint: .isDirectory)
    let arrivals = MobileArrivals.disk(
      saving: root.appending(path: "Documents", directoryHint: .isDirectory),
      arrivingIn: root.appending(path: "Arriving", directoryHint: .isDirectory)
    )
    return (root, arrivals)
  }

  // Whether nothing is left arriving: only each visit's own folder, empty, as each arrival's folder went.
  private static func nothingArriving(in root: URL) throws -> Bool {
    try OnDisk.everything(under: root.appending(path: "Arriving"))
      .allSatisfy { !$0.contains("/") }
  }

  @Test(
    "two files and a folder copied on the Mac wait for Bring, then are saved whole in its folder, with Share…",
    .enabled(if: Frame.pictureDecodes)
  )
  func bringsTwoFilesAndAFolder() async throws {
    let (root, arrivals) = Self.folders()
    defer { try? FileManager.default.removeItem(at: root) }
    let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    let stage = try await letGo(on: link, by: host, arrivals: arrivals)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let offered = try SideStream<FileMessage>.offered(1, files: Self.items, from: Self.copied.source)
    try await host.control.send(.filesOffered(offered))
    await eventually { stage.visit.shown?.chrome.transfer?.action == "Bring" }
    stage.visit.send(.bringFiles)
    let stream = try #require(await streams.next())
    let end = try await stream.sendFiles(Self.items, from: Self.copied.source, as: offered)
    #expect(end == .landed(FileLanding(outcome: .saved, name: "a.txt")))
    let studio = root.appending(path: "Documents/Studio", directoryHint: .isDirectory)
    #expect(try OnDisk.files(under: studio) == ["Photos/one.heic", "a.txt", "b.pdf"])
    #expect((try? Data(contentsOf: studio.appending(path: "Photos/one.heic"))) == .noise(3_000))
    #expect(try Self.nothingArriving(in: root))
    await eventually { stage.visit.shown?.chrome.transfer?.mark == .done }
    #expect(stage.visit.shown?.chrome.transfer?.line == "3 items are in Files › Echo › Studio.")
    #expect(stage.visit.shown?.chrome.transfer?.action == "Share…")
    #expect(stage.visit.shown?.chrome.transferAction == .shareFiles)
    let shared = Recorder<[String]>()
    stage.pane.stage.share = { items in shared.record(items.map(\.lastPathComponent)) }
    stage.visit.send(.shareFiles)
    #expect(shared.all == [["a.txt", "b.pdf", "Photos"]])
    stage.visit.disconnect()
  }

  @Test(
    "files of which only some could be saved say how many of them are in Files, tell the Mac they couldn't all be, and share those",
    .enabled(if: Frame.pictureDecodes)
  )
  func someSaved() async throws {
    let root = FileManager.default.temporaryDirectory
      .appending(path: UUID().uuidString, directoryHint: .isDirectory)
    defer { try? FileManager.default.removeItem(at: root) }
    let studio = root.appending(path: "Documents/Studio", directoryHint: .isDirectory)
    let arriving = root.appending(path: "Arriving/visit", directoryHint: .isDirectory)
    let firstOnly = MobileArrivals { _ in
      ArrivalFolder.disk(at: arriving) { items in
        KeptItems(moved: SavedFolder.save(Array(items.prefix(1)), in: studio).moved, left: Array(items.dropFirst()))
      }
    }
    let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    let stage = try await letGo(on: link, by: host, arrivals: firstOnly)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let offered = try SideStream<FileMessage>.offered(1, files: Self.items, from: Self.copied.source)
    try await host.control.send(.filesOffered(offered))
    await eventually { stage.visit.shown?.chrome.transfer?.action == "Bring" }
    stage.visit.send(.bringFiles)
    let stream = try #require(await streams.next())
    let end = try await stream.sendFiles(Self.items, from: Self.copied.source, as: offered)
    #expect(end == .failed(.couldntWrite))
    #expect(try OnDisk.files(under: studio) == ["a.txt"])
    #expect(try Self.nothingArriving(in: root))
    await eventually { stage.visit.shown?.chrome.transfer?.mark == .problem }
    #expect(stage.visit.shown?.chrome.transfer?.line == "1 of 3 items is in Files › Echo › Studio.")
    #expect(stage.visit.shown?.chrome.transfer?.action == "Share…")
    let shared = Recorder<[String]>()
    stage.pane.stage.share = { items in shared.record(items.map(\.lastPathComponent)) }
    stage.visit.send(.shareFiles)
    #expect(shared.all == [["a.txt"]])
    stage.visit.disconnect()
  }

  @Test(
    "the share sheet covers the picture while it is up, so nothing goes to the Mac, even as Echo's own cover goes",
    .enabled(if: Frame.pictureDecodes)
  )
  func shareSheetCovers() async throws {
    let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    let stage = try await letGo(on: link, by: host)
    stage.pane.input.keyChanged(true, for: stage)
    #expect(stage.pane.input.controlling)
    stage.pane.sharing(true)
    #expect(!stage.pane.input.controlling)
    stage.visit.cover(true)
    stage.visit.cover(false)
    #expect(!stage.pane.input.controlling)
    stage.pane.sharing(false)
    #expect(stage.pane.input.controlling)
    stage.visit.disconnect()
  }

  @Test(
    "a second bring of the same files is saved beside the first under free names, never over them",
    .enabled(if: Frame.pictureDecodes)
  )
  func bringsAgainBeside() async throws {
    let (root, arrivals) = Self.folders()
    defer { try? FileManager.default.removeItem(at: root) }
    let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    let stage = try await letGo(on: link, by: host, arrivals: arrivals)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let one = [URL(filePath: "/d/a.txt")]
    for id in UInt32(1)...2 {
      stage.pane.input.keyChanged(true, for: stage)
      stage.pane.input.keyChanged(true, inFront: false, for: stage)
      let offered = try SideStream<FileMessage>.offered(id, files: one, from: Self.copied.source)
      try await host.control.send(.filesOffered(offered))
      await eventually { stage.visit.shown?.chrome.transfer?.action == "Bring" }
      stage.visit.send(.bringFiles)
      let stream = try #require(await streams.next())
      _ = try await stream.sendFiles(one, from: Self.copied.source, as: offered)
      await eventually { stage.visit.shown?.chrome.transfer?.mark == .done }
    }
    let studio = root.appending(path: "Documents/Studio", directoryHint: .isDirectory)
    #expect(try OnDisk.files(under: studio) == ["a 2.txt", "a.txt"])
    #expect(stage.visit.shown?.chrome.transfer?.line == "a 2.txt is in Files › Echo › Studio.")
    stage.visit.disconnect()
  }

  @Test(
    "files cancelled halfway leave nothing behind, neither saved nor still arriving",
    .enabled(if: Frame.pictureDecodes)
  )
  func cancelHalfwayLeavesNothing() async throws {
    let (root, arrivals) = Self.folders()
    defer { try? FileManager.default.removeItem(at: root) }
    let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    let stage = try await letGo(on: link, by: host, arrivals: arrivals)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let bytes: UInt64 = 300_000
    let offered = try #require(FilesOffered(id: 1, purpose: .pastedFiles, items: 1, bytes: bytes, name: "movie.mov"))
    try await host.control.send(.filesOffered(offered))
    await eventually { stage.visit.shown?.chrome.transfer?.action == "Bring" }
    stage.visit.send(.bringFiles)
    let stream = try #require(await streams.next())
    _ = try await stream.next()
    let offer = try #require(FileOffer(purpose: .pastedFiles, items: 1, bytes: bytes, name: "movie.mov"))
    try await stream.send(.offer(offer))
    #expect(try await stream.next() == .accept)
    let place = try #require(WirePath(["movie.mov"]))
    let entry = try #require(FileEntry(path: place, changed: 0, item: .file(size: bytes, runs: false)))
    try await stream.send(.entry(entry))
    try await stream.send(.data(try #require(FileData(Data(count: 3_000)))))
    let arriving = root.appending(path: "Arriving", directoryHint: .isDirectory)
    await eventually { (try? OnDisk.files(under: arriving))?.isEmpty == false }
    clock.advance(by: VisitFiles.fetchDelay)
    await eventually { stage.visit.shown?.chrome.transfer?.mark == .going }
    stage.visit.send(.cancelTransfer)
    #expect(try await stream.next() == .failed(.cancelled))
    await stream.end()
    await eventually { stage.visit.shown?.chrome.transfer?.line == "Cancelled. Nothing was kept on this iPhone." }
    #expect(try Self.nothingArriving(in: root))
    #expect(try OnDisk.files(under: root.appending(path: "Documents")).isEmpty)
    stage.visit.disconnect()
  }

  @Test(
    "files that leave too little room here are refused before anything arrives, and the card says so",
    .enabled(if: Frame.pictureDecodes)
  )
  func noRoomRefused() async throws {
    let opened = Recorder<Bool>()
    let full = MobileArrivals { _ in
      ArrivalFolder(
        room: { 1 << 20 },
        arrival: {
          opened.record(true)
          return nil
        },
        keep: { KeptItems(moved: $0) },
        reveal: { _ in },
        clear: {}
      )
    }
    let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    let stage = try await letGo(on: link, by: host, arrivals: full)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let offered = try SideStream<FileMessage>.offered(1, files: Self.items, from: Self.copied.source)
    try await host.control.send(.filesOffered(offered))
    await eventually { stage.visit.shown?.chrome.transfer?.action == "Bring" }
    stage.visit.send(.bringFiles)
    let stream = try #require(await streams.next())
    #expect(try await stream.sendFiles(Self.items, from: Self.copied.source, as: offered) == .refused(.noRoom))
    await eventually { stage.visit.shown?.chrome.transfer?.mark == .problem }
    let size = ByteCountFormatter.string(fromByteCount: Int64(offered.bytes), countStyle: .file)
    #expect(stage.visit.shown?.chrome.transfer?.line == "This iPhone has no room for \(size). Nothing was brought.")
    #expect(opened.all.isEmpty)
    stage.visit.disconnect()
  }
}
