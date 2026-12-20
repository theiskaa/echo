import EchoLink
import EchoModel
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoFront

/// Files sent and dropped while the person watches a Mac they may control, through a whole visit to a Mac played on the
/// other end of a link in memory.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct VisitWatchingFilesTests {
  private let clock = ManualClock()
  private let homeKey = KeyHash.sample("Home")
  private let studioKey = KeyHash.sample("Studio")

  private var studio: PairedMac {
    PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
  }

  // A visit from `here` to Studio showing its picture, watched, with sent files chosen to be saved; Studio says it
  // keeps files sent so when `keeps`, and otherwise answers nothing of it.
  private func watching(
    here: Here = .iPad,
    keeps: Bool = false
  ) async throws -> (Visit, EchoLink.Link, close: @Sendable () -> Void) {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link)])
    front.facts.here = here
    front.facts.sentFiles = .save
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.welcome()
    if keeps {
      // Welcomed again as it lets the viewer in, before it says anything else, as a Mac that reads the ask is.
      try await mac.welcomeAgain()
      while try await mac.control.receive() != .keepsSentFilesWanted(KeepsSentFilesWanted()) {}
      try await mac.control.send(.keepsSentFiles(KeepsSentFiles()))
    }
    try await mac.startPicture()
    try await mac.video.send(.picture())
    await untilObserved { visit.shown?.chrome.hasPicture == true }
    return (visit, mac, close)
  }

  // A file of a few bytes on this device, in a folder of its own.
  private static func file() throws -> URL {
    let folder = FileManager.default.temporaryDirectory
      .appending(path: UUID().uuidString, directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let file = folder.appending(path: "Notes.txt")
    try Data("notes".utf8)
      .write(to: file)
    return file
  }

  @Test(
    "Echo taking control for files says why until the person chooses Watch, which gives control back",
    .enabled(if: Frame.pictureDecodes)
  )
  func takenForFilesSaysWhy() async throws {
    let (visit, _, close) = try await watching()
    defer { close() }
    let switches = try #require(visit.shown?.switches)
    #expect(visit.takeControl(for: .files))
    #expect(visit.shown?.chrome.chosen == .controlling)
    #expect(visit.shown?.takenFor == .files)
    #expect(visit.shown?.switches == switches + 1)
    visit.send(.watch)
    #expect(visit.shown?.takenFor == nil)
    visit.send(.control)
    #expect(visit.shown?.takenFor == nil)
    visit.disconnect()
  }

  @Test(
    "control isn't taken for files on a locked Mac",
    .enabled(if: Frame.pictureDecodes)
  )
  func lockedTakesNothing() async throws {
    let (visit, mac, close) = try await watching()
    defer { close() }
    try await mac.control.send(.notice(.locked))
    await untilObserved { visit.paletteStanding == .locked }
    #expect(visit.takeForFiles() == nil)
    #expect(visit.shown?.chrome.chosen == .watching)
    #expect(visit.shown?.takenFor == nil)
    visit.disconnect()
  }

  @Test(
    "files picked to be saved go to a Mac that keeps them while watching, at no place, and control stays as it was",
    .enabled(if: Frame.pictureDecodes)
  )
  func savedWhileWatching() async throws {
    let (visit, mac, close) = try await watching(keeps: true)
    defer { close() }
    var streams = mac.fileStreams()
      .makeAsyncIterator()
    let files = try #require(visit.files)
    files.send(.files([try Self.file()]), holds: { true })
    let stream = try #require(await streams.next())
    guard case .offer(let offer) = try await stream.next() else {
      Issue.record("nothing was offered")
      return
    }
    #expect(offer.purpose == .kept && offer.x == 0 && offer.y == 0)
    #expect(visit.shown?.chrome.chosen == .watching)
    await stream.end()
    visit.disconnect()
  }

  @Test(
    "files picked while watching are saved where the person chose Save, whether or not the Mac keeps them",
    .enabled(if: Frame.pictureDecodes)
  )
  func routeWhileWatching() async throws {
    let (keeping, _, closeKeeping) = try await watching(keeps: true)
    defer { closeKeeping() }
    #expect(keeping.sendRoute == .save)
    keeping.disconnect()
    let (older, _, closeOlder) = try await watching(keeps: false)
    defer { closeOlder() }
    #expect(older.sendRoute == .save)
    older.disconnect()
  }

  @Test(
    "control Echo took for files holds until the person switches, and not again once they take it back by hand",
    .enabled(if: Frame.pictureDecodes)
  )
  func takenControlHolds() async throws {
    let (visit, _, close) = try await watching()
    defer { close() }
    let holds = try #require(visit.takeForFiles())
    #expect(holds())
    visit.send(.watch)
    #expect(!holds())
    visit.send(.control)
    #expect(!holds())
    visit.disconnect()
  }

  @Test(
    "files let go on the picture while watching on an iPad take control first, then go; a Mac takes none so",
    .enabled(if: Frame.pictureDecodes)
  )
  func dropWhileWatching() async throws {
    let (pad, _, closePad) = try await watching(here: .iPad)
    defer { closePad() }
    let padFiles = try #require(pad.files)
    #expect(padFiles.drag(over: true))
    var read = false
    padFiles.drop(x: 10, y: 10) {
      read = true
      return nil
    }
    #expect(read)
    #expect(pad.shown?.chrome.chosen == .controlling)
    #expect(pad.shown?.takenFor == .files)
    pad.disconnect()
    let (mac, _, closeMac) = try await watching(here: .mac)
    defer { closeMac() }
    let macFiles = try #require(mac.files)
    #expect(!macFiles.drag(over: true))
    read = false
    macFiles.drop(x: 10, y: 10) {
      read = true
      return nil
    }
    #expect(!read)
    #expect(mac.shown?.chrome.chosen == .watching)
    mac.disconnect()
  }

  @Test(
    "files dropped while watching on an iPad go on the next connection as control comes back, before its picture draws",
    .enabled(if: Frame.pictureDecodes)
  )
  func dropGoesAcrossAReconnect() async throws {
    let (link, mac, closeFirst) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let (again, macAgain, closeAgain) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { closeAgain() }
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link), .success(again)])
    front.facts.here = .iPad
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.letInWithPicture()
    await untilObserved { visit.shown?.chrome.hasPicture == true }
    let files = try #require(visit.files)
    var streams = mac.fileStreams()
      .makeAsyncIterator()
    var streamsAgain = macAgain.fileStreams()
      .makeAsyncIterator()
    let file = try Self.file()
    defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
    files.drop(x: 10, y: 10) { .files([file]) }
    #expect(visit.shown?.chrome.chosen == .controlling)
    let stream = try #require(await streams.next())
    guard case .offer = try await stream.next() else {
      Issue.record("the drop wasn't offered")
      return
    }
    closeFirst()
    try await macAgain.welcome()
    try await macAgain.startPicture()
    let offeredAgain = try #require(await streamsAgain.next())
    guard case .offer(let offer) = try await offeredAgain.next() else {
      Issue.record("the drop wasn't offered again")
      return
    }
    #expect(offer.name == "Notes.txt")
    await offeredAgain.end()
    visit.disconnect()
  }
}
