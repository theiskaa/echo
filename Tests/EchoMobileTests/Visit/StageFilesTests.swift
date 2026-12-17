import EchoFront
import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoFront
@testable import EchoMobile

/// What a Mac's copies do on this device, through a whole visit to a Mac played on the other end of a link in memory:
/// a picture comes by itself after a let go and lands on the clipboard once, a copy made here meanwhile keeps its
/// place, files wait for Bring and are saved in the Mac's folder, and the card goes a moment after the person could
/// read it.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct StageFilesTests {
  // This device's clipboard: what is on it and its change count.
  private final class Board {
    var count = 1
    var pictures: [Data] = []
  }

  private let suite: TestDefaults
  let clock = ManualClock()
  private let board = Board()
  let viewerKey = KeyHash.sample("iPhone")
  let hostKey = KeyHash.sample("Studio")

  init() throws {
    suite = try TestDefaults()
  }

  @Test(
    "a picture copied on the Mac comes by itself after a let go and lands on this device's clipboard exactly once",
    .enabled(if: Frame.pictureDecodes)
  )
  func pictureLandsOnce() async throws {
    let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    let stage = try await letGo(on: link, by: host)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let offered = try SideStream<FileMessage>.offered(1, picture: .png)
    try await host.control.send(.filesOffered(offered))
    let stream = try #require(await streams.next())
    let end = try await stream.sendPicture(.png, as: offered)
    #expect(end == .landed(FileLanding(outcome: .onClipboard, name: "Picture.png")))
    #expect(board.pictures == [.png])
    stage.visit.disconnect()
  }

  @Test(
    "a copy made on this device after the let go keeps its place, and the Mac's picture is left off the clipboard",
    .enabled(if: Frame.pictureDecodes)
  )
  func newerCopyHereWins() async throws {
    let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    let stage = try await letGo(on: link, by: host)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    board.count += 1
    let offered = try SideStream<FileMessage>.offered(1, picture: .png)
    try await host.control.send(.filesOffered(offered))
    let stream = try #require(await streams.next())
    let end = try await stream.sendPicture(.png, as: offered)
    #expect(end != .landed(FileLanding(outcome: .onClipboard, name: "Picture.png")))
    #expect(board.pictures.isEmpty)
    stage.visit.disconnect()
  }

  @Test(
    "the card of a picture landed while covered stays until the person could read it, then goes a moment after",
    .enabled(if: Frame.pictureDecodes)
  )
  func cardGoesOnceSeen() async throws {
    let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    let stage = try await letGo(on: link, by: host)
    stage.pane.input.keyChanged(true, for: stage)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    stage.visit.cover(true)
    let offered = try SideStream<FileMessage>.offered(1, picture: .png)
    try await host.control.send(.filesOffered(offered))
    let stream = try #require(await streams.next())
    _ = try await stream.sendPicture(.png, as: offered)
    await eventually { stage.visit.shown?.chrome.transfer?.mark == .done }
    clock.advance(by: Motion.passingNote * 2)
    await settle()
    #expect(stage.visit.shown?.chrome.transfer?.mark == .done)
    #expect(stage.visit.announcement == nil)
    stage.visit.cover(false)
    #expect(stage.visit.announcement?.words == stage.visit.shown?.chrome.transfer?.line)
    await clock.until(asleep: Motion.passingNote)
    clock.advance(by: Motion.passingNote)
    await eventually { stage.visit.shown?.chrome.transfer == nil }
    stage.visit.disconnect()
  }

  @Test(
    "each picture landed is read out once as it shows, the next one too though its words are the same",
    .enabled(if: Frame.pictureDecodes)
  )
  func eachLandingReadOnce() async throws {
    let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    let stage = try await letGo(on: link, by: host)
    stage.pane.input.keyChanged(true, for: stage)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    var read: [CardAnnouncement] = []
    for id in UInt32(1)...2 {
      stage.pane.input.keyChanged(true, inFront: false, for: stage)
      stage.pane.input.keyChanged(true, for: stage)
      let offered = try SideStream<FileMessage>.offered(id, picture: .png)
      try await host.control.send(.filesOffered(offered))
      let stream = try #require(await streams.next())
      _ = try await stream.sendPicture(.png, as: offered)
      await eventually { stage.visit.announcement?.number == Int(id) }
      read.append(try #require(stage.visit.announcement))
      stage.visit.redraw()
      #expect(stage.visit.announcement == read.last)
    }
    #expect(read.map(\.words) == [read[0].words, read[0].words])
    stage.visit.disconnect()
  }

  // A visit to Studio on `link`, `host` showing its picture and answering, controlled with the stage in front, then
  // the stage out of front, which lets go of the Mac, so what it copies next comes here.
  func letGo(on link: Link, by host: Link, arrivals: MobileArrivals = .refusing) async throws -> StageController {
    let stage = try await controlled(on: link, by: host, arrivals: arrivals)
    stage.pane.input.keyChanged(true, inFront: false, for: stage)
    return stage
  }

  // A visit to Studio on `link`, `host` showing its picture and answering, controlled with the stage in front; what
  // other apps hand the stage is copied into `copies`.
  func controlled(
    on link: Link,
    by host: Link,
    arrivals: MobileArrivals = .refusing,
    copies: URL = .temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
  ) async throws -> StageController {
    let stage = try await makeStage(link, arrivals: arrivals, copies: copies)
    stage.enter(.active)
    stage.visit.connect(to: "Studio.local", called: "Studio", expecting: hostKey)
    let mac = AnsweringMac(host)
    try await mac.showPicture()
    await eventually { stage.visit.shown?.chrome.hasPicture == true }
    stage.pane.input.keyChanged(true, for: stage)
    stage.visit.send(.control)
    await eventually { stage.pane.input.controlling }
    return stage
  }

  private func makeStage(_ link: Link, arrivals: MobileArrivals, copies: URL) async throws -> StageController {
    let identity = Identity.sample("iPhone")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    try await store.remember(PairedMac(name: "Studio", address: "Studio.local", key: hostKey, mayConnectHere: false))
    let board = board
    let pasteboard = Pasteboard(
      changeCount: { board.count },
      isPrivate: { false },
      hasText: { false },
      items: { 1 },
      text: { nil },
      put: { _ in board.count += 1 },
      hasPicture: { !board.pictures.isEmpty },
      putPicture: { png in
        board.pictures.append(png)
        board.count += 1
        return true
      }
    )
    return StageController(
      device: ThisDevice(identity: identity, store: store),
      kind: .iPhone,
      preferences: MobilePreferences(suite.defaults, kind: .iPhone),
      seams: .test(
        clock: clock,
        dial: { _, _, _, _, _ throws(LinkError) in link },
        pasteboard: pasteboard,
        arrivals: arrivals,
        copies: copies
      ),
      uncover: {},
      onChange: {}
    )
  }
}
