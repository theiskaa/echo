import CoreGraphics
import EchoFrontTestSupport
import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoFront
@testable import EchoMobile

/// Pastes and drops through a whole visit to a Mac played on the other end of a link in memory, each step held by the
/// test apart: an app handing its copy over, the Mac landing each transfer, the Mac reading the input lane, and the Mac
/// drawing the display asked for. What each ⌘V pasted is what the Mac's clipboard held as it read it.
@Suite(.timeLimit(.minutes(1)), .enabled(if: Frame.pictureDecodes))
@MainActor
final class StagePasteOrderTests {
  // This device's clipboard: the types of each item, its text, its items, and its change count.
  private final class Board {
    var types: [[String]] = []
    var text: String?
    var handed: [HandedItem] = []
    var picture: Data?
    var count = 1

    func copy(text copied: String) {
      types = [["public.utf8-plain-text"]]
      text = copied
      handed = []
      picture = nil
      count += 1
    }

    func copy(picture png: Data) {
      types = [["public.png"]]
      text = nil
      handed = []
      picture = png
      count += 1
    }

    func copy(_ items: [HandedItem]) {
      types = items.map(\.types)
      text = nil
      handed = items
      picture = nil
      count += 1
    }
  }

  private let choices = PreferenceStore.inMemory()
  private let clock = ManualClock()
  private let board = Board()
  private let viewerKey = KeyHash.sample("iPhone")
  private let hostKey = KeyHash.sample("Studio")
  // Echo's own folder for what other apps hand it, made fresh for each test and removed after it.
  private let copies = URL.temporaryDirectory.appending(path: "Echo order \(UUID())", directoryHint: .isDirectory)

  isolated deinit {
    try? FileManager.default.removeItem(at: copies)
  }

  // A stage dialing each of `links` in turn, controlling Studio over the first, which shows display 1 of two.
  private func controlled(over links: [Link], by host: Link) async throws -> (StageController, AnsweringMac) {
    let identity = Identity.sample("iPhone")
    let store = PairedMacsStore(keeping: .unsaved(), seal: identity.seal)
    try await store.remember(PairedMac(name: "Studio", address: "Studio.local", key: hostKey, mayConnectHere: false))
    let board = board
    let pasteboard = Pasteboard(
      changeCount: { board.count },
      isPrivate: { false },
      hasText: { board.text != nil },
      items: { board.types.count },
      text: { board.text },
      put: { _ in },
      hasPicture: { false },
      putPicture: { _ in false },
      types: { board.types },
      picture: { board.picture },
      handed: { board.handed }
    )
    let dialed = Mutex(links)
    let stage = StageController(
      device: ThisDevice(identity: identity, store: store),
      kind: .iPhone,
      preferences: MobilePreferences(choices, kind: .iPhone),
      seams: .test(
        clock: clock,
        dial: { _, name, _, _, _ throws(LinkError) in
          guard let link = dialed.withLock({ $0.isEmpty ? nil : $0.removeFirst() }) else {
            throw .unreachable(name)
          }
          return link
        },
        pasteboard: pasteboard,
        copies: copies
      ),
      uncover: {},
      onChange: {}
    )
    stage.enter(.active)
    stage.visit.connect(to: "Studio.local", called: "Studio", expecting: hostKey)
    let answering = try await shown(by: host)
    await eventually { stage.visit.shown?.chrome.hasPicture == true }
    stage.pane.input.keyChanged(true, for: stage)
    stage.visit.send(.control)
    await eventually { stage.pane.input.controlling }
    return (stage, answering)
  }

  // Studio lets the viewer in over `host` and tells its two displays, streaming `display`; its picture draws only once
  // `draws` says so.
  private func shown(by host: Link, streaming display: UInt32 = 1, draws: Bool = true) async throws -> AnsweringMac {
    let answering = AnsweringMac(host)
    try await answering.letIn()
    let displays = [1, 2].map { id in
      DisplayInfo(id: id, name: "", pixelWidth: 64, pixelHeight: 64, pointWidth: 32, pointHeight: 32)
    }
    try await host.control.send(.displays(Displays(firstOf: displays)))
    try await host.control.send(.streamStarted(StreamStarted(generation: 1, display: display, width: 64, height: 64)))
    if draws {
      try await host.video.send(.picture())
    }
    return answering
  }

  // A file whose app hands it over only when the test says: each hand-over asked for, with the folder it goes in.
  private func held(_ name: String, into handing: Told<HandOver>) -> HandedItem {
    HandedItem(types: ["com.adobe.pdf"], name: name, loadsPicture: false) { _, folder, _, copied in
      handing.record(HandOver(folder: folder, copied: copied))
      return {}
    }
  }

  // A click of the primary button at `point` on a picture of `size`.
  private func click(_ input: StageInput, at point: CGPoint, in size: CGSize) {
    input.press(Click.primary, at: point, in: size, time: .zero, by: .keyOrClick, reach: ClickCount.pointerReach)
    input.release(Click.primary, at: point, in: size)
  }

  // A file picked here, alone in a folder of its own under Echo's copies.
  private func picked(_ name: String) throws -> URL {
    let folder = copies.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let file = folder.appending(path: name)
    try Data(name.utf8)
      .write(to: file)
    return file
  }

  // The app hands the file over: written where it was asked to go.
  private func handOver(_ handing: HandOver, named name: String) throws {
    let file = handing.folder.appending(path: name)
    try Data(name.utf8)
      .write(to: file)
    handing.copied(file)
  }

  // Studio's picture is let go of and taken back.
  private func retaken(_ stage: StageController) async {
    stage.visit.send(.watch)
    await eventually { !stage.pane.input.controlling }
    stage.visit.send(.control)
    await eventually { stage.pane.input.controlling }
  }

  @Test("a key that takes the stage out of front as a picture's paste goes waits behind it, and the paste lands")
  func outOfFrontAfterPaste() async throws {
    for back in [true, false] {
      let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
      defer { close() }
      let (stage, _) = try await controlled(over: [link], by: host)
      let mac = PastingMac(host, holding: "old")
      board.copy(picture: Data([1, 2, 3]))
      stage.pane.input.paste()
      await mac.took(1)
      // A window of the system's in the stage's own scene takes the key for a moment, as a key the iPad answers does.
      stage.pane.input.keyChanged(true, inFront: false, for: stage)
      if back {
        stage.pane.input.keyChanged(true, for: stage)
      }
      await settle()
      try await mac.land(mac.taken[0])
      await eventually { mac.pasted.all.count == 1 }
      await settle()
      #expect(mac.pasted.all == [HeldPicture.name], "back: \(back)")
      #expect(stage.visit.shown?.chrome.transfer?.line != ViewerWords.cancelled("Studio"), "back: \(back)")
      // Out of front, the let go goes once the paste ended.
      await eventually { mac.letGone == (back ? 0 : 1) }
      #expect(mac.letGone == (back ? 0 : 1), "back: \(back)")
      stage.visit.disconnect()
    }
  }

  @Test("a picture's paste on its way goes on through a pause of a quiet link, and lands")
  func pauseKeepsPaste() async throws {
    let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    let (stage, _) = try await controlled(over: [link], by: host)
    let mac = PastingMac(host, holding: "old")
    board.copy(picture: Data([1, 2, 3]))
    stage.pane.input.paste()
    await mac.took(1)
    let stops = Told<Bool>()
    stage.pane.input.follow(for: stops, StageFollower(controlChanged: { stops.record($0) }))
    // The link says nothing past a second, again if its watch wasn't waiting on the clock yet, well short of the link
    // being given up: control pauses, and comes back once a probe is answered.
    for _ in 0..<3 where !stops.all.contains(false) {
      clock.advance(by: .milliseconds(1_250))
      await settle(turns: 20_000)
    }
    #expect(stops.all.contains(false))
    try await mac.land(mac.taken[0])
    await eventually { mac.pasted.all.count == 1 }
    await settle()
    #expect(mac.pasted.all == [HeldPicture.name])
    #expect(stage.visit.shown?.chrome.transfer?.line != ViewerWords.cancelled("Studio"))
    stage.visit.disconnect()
  }

  @Test("control given back and taken again while files go, the Mac never pastes them; once it says so, ⌘V sends them")
  func retakenWhileSent() async throws {
    let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    let (stage, _) = try await controlled(over: [link], by: host)
    let mac = PastingMac(host, holding: "old")
    let handing = Told<HandOver>()
    board.copy([held("A", into: handing)])
    stage.pane.input.paste()
    await handing.until { [handing] in handing.all.count == 1 }
    try handOver(handing.told(0), named: "A.pdf")
    await mac.took(1)
    await retaken(stage)
    let first = try mac.taken(at: 0)
    await mac.readLetGo(after: first)
    // The first, sent whole before the let go, is dropped by the Mac, which says so; only then is it read again.
    try await mac.land(first)
    await eventually { stage.visit.files?.transfer.map { if case .ended = $0.stage { true } else { false } } == true }
    await settle()
    stage.pane.input.paste()
    await handing.until { [handing] in handing.all.count == 2 }
    try handOver(handing.told(1), named: "A.pdf")
    await mac.took(2)
    try await mac.land(mac.taken(at: 1))
    await eventually { mac.pasted.all.count == 1 }
    await settle()
    #expect(mac.pasted.all == ["A.pdf"])
    #expect(mac.vs.all.isEmpty)
    stage.visit.disconnect()
  }

  @Test("files pasted behind a drop and given back before their turn never go, so text pasted since stays on the Mac")
  func pasteBehindDropGivenBack() async throws {
    let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    let (stage, _) = try await controlled(over: [link], by: host)
    let mac = PastingMac(host, holding: "old")
    stage.pane.events.dropped(1000, 2000, [.written("D")])
    await mac.took(1)
    let handing = Told<HandOver>()
    board.copy([held("A", into: handing)])
    stage.pane.input.paste()
    await handing.until { [handing] in handing.all.count == 1 }
    try handOver(handing.told(0), named: "A.pdf")
    await eventually { stage.visit.shown?.chrome.transfer?.detail != nil }
    await retaken(stage)
    board.copy(text: "B")
    stage.pane.input.paste()
    await eventually { mac.pasted.all.count == 1 }
    mac.landsAtOnce()
    try await mac.land(mac.taken(at: 0))
    await settle()
    stage.pane.input.paste()
    await eventually { mac.pasted.all.count == 2 }
    await settle()
    #expect(mac.taken.count == 1)
    #expect(mac.pasted.all == ["B", "B"])
    #expect(mac.vsComeUp)
    stage.visit.disconnect()
  }

  @Test("a ⌘V with nothing new behind files on their way pastes what the Mac holds, and each paste lands in its turn")
  func unchangedThenNewer() async throws {
    let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    let (stage, _) = try await controlled(over: [link], by: host)
    let mac = PastingMac(host, holding: "old")
    board.copy([.written("A")])
    stage.pane.input.paste()
    await mac.took(1)
    stage.pane.input.paste()
    let handing = Told<HandOver>()
    board.copy([held("B", into: handing)])
    stage.pane.input.paste()
    await eventually { mac.pasted.all.count == 1 }
    #expect(mac.pasted.all == ["old"])
    try await mac.land(mac.taken(at: 0))
    await eventually { mac.pasted.all.count == 2 }
    await handing.until { [handing] in handing.all.count == 1 }
    try handOver(handing.told(0), named: "B.pdf")
    mac.landsAtOnce()
    await eventually { mac.pasted.all.count == 3 }
    await settle()
    #expect(mac.pasted.all == ["old", "A.pdf", "B.pdf"])
    #expect(mac.vsComeUp)
    stage.visit.disconnect()
  }

  @Test("text pasted twice behind files waits for them, then pastes both times, and the next ⌘V pastes it there")
  func textTwiceBehindFiles() async throws {
    for lands in [false, true] {
      let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
      defer { close() }
      let (stage, _) = try await controlled(over: [link], by: host)
      let mac = PastingMac(host, holding: "old")
      board.copy([.written("A")])
      stage.pane.input.paste()
      await mac.took(1)
      board.copy(text: "B")
      stage.pane.input.paste()
      stage.pane.input.paste()
      await settle()
      #expect(mac.pasted.all.isEmpty, "lands: \(lands)")
      if lands {
        try await mac.land(mac.taken(at: 0))
      } else {
        try await mac.fail(mac.taken(at: 0))
      }
      await eventually { mac.pasted.all.count == (lands ? 3 : 2) }
      await settle()
      stage.pane.input.paste()
      await eventually { mac.pasted.all.count == (lands ? 4 : 3) }
      await settle()
      let pasted = lands ? ["A.pdf", "B", "B", "B"] : ["B", "B", "B"]
      #expect(mac.pasted.all == pasted, "lands: \(lands)")
      #expect(mac.vsComeUp, "lands: \(lands)")
      stage.visit.disconnect()
    }
  }

  @Test("a click waiting behind a paste being read leaves the pointer's place where the Mac had it, as it may never go")
  func pointerPlaceIsWhatWent() async throws {
    let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    let (stage, _) = try await controlled(over: [link], by: host)
    _ = PastingMac(host, holding: "old")
    let input = stage.pane.input
    let picture = CGSize(width: 100, height: 100)
    click(input, at: CGPoint(x: 10, y: 10), in: picture)
    let before = try #require(input.pointerPlace)
    let handing = Told<HandOver>()
    board.copy([held("A", into: handing)])
    input.paste()
    await handing.until { [handing] in handing.all.count == 1 }
    click(input, at: CGPoint(x: 90, y: 90), in: picture)
    #expect(input.pointerPlace == before)
    stage.visit.disconnect()
  }

  @Test("files picked behind a drop on its way are never offered once what they were picked for stopped holding")
  func pickedBehindADropWithdrawn() async throws {
    let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    let (stage, _) = try await controlled(over: [link], by: host)
    let mac = PastingMac(host, holding: "old")
    stage.pane.events.dropped(1000, 2000, [.written("W")])
    await mac.took(1)
    let file = try picked("Notes.txt")
    let holds = Mutex(true)
    try #require(stage.visit.files)
      .drop(x: 10, y: 10, holds: { holds.withLock { $0 } }, read: { .files([file]) })
    holds.withLock { $0 = false }
    try await mac.land(mac.taken(at: 0))
    let cancelled = ViewerWords.cancelled("Studio")
    await eventually { stage.visit.shown?.chrome.transfer?.line == cancelled || mac.taken.count > 1 }
    #expect(mac.taken.count == 1)
    stage.visit.disconnect()
  }

  @Test("files handed over once another display was chosen never wait behind a drop, their copies gone at once")
  func handedOverElsewhereGoesAtOnce() async throws {
    let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { close() }
    let (stage, _) = try await controlled(over: [link], by: host)
    let mac = PastingMac(host, holding: "old")
    stage.pane.events.dropped(1000, 2000, [.written("W")])
    await mac.took(1)
    let file = try picked("Notes.txt")
    let folder = file.deletingLastPathComponent()
    let (handed, hand) = AsyncStream<HandedOver?>.makeStream()
    try #require(stage.visit.files)
      .drop(x: 10, y: 10) {
        .promised(name: "Notes.txt", count: 1) {
          var waiting = handed.makeAsyncIterator()
          return await waiting.next() ?? nil
        }
      }
    stage.visit.send(.showDisplay(2))
    stage.visit.send(.showDisplay(1))
    hand.yield(HandedOver(files: [file], folder: folder, missed: 0))
    await eventually { !FileManager.default.fileExists(atPath: folder.path) }
    #expect(!FileManager.default.fileExists(atPath: folder.path))
    #expect(mac.taken.count == 1)
    try await mac.land(mac.taken(at: 0))
    stage.visit.disconnect()
  }

  // The drop ahead of it went whole before the link broke and may have landed, so it never goes again.
  @Test("a drop waiting behind another as the link breaks goes once back on the same display, before its picture draws")
  func dropKeptOverReconnect() async throws {
    let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let (again, hostAgain, closeAgain) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { closeAgain() }
    let (stage, _) = try await controlled(over: [link, again], by: host)
    let mac = PastingMac(host, holding: "old")
    stage.pane.events.dropped(1000, 2000, [.written("W")])
    await mac.took(1)
    stage.pane.events.dropped(1000, 2000, [.written("X")])
    await eventually { stage.visit.shown?.chrome.transfer?.detail != nil }
    close()
    let macAgain = PastingMac(hostAgain, holding: "old")
    macAgain.landsAtOnce()
    _ = try await shown(by: hostAgain, draws: false)
    await eventually { macAgain.taken.count == 1 }
    await settle()
    #expect(macAgain.taken.map(\.offer.name) == ["X.pdf"])
    stage.visit.disconnect()
  }

  @Test("a drop sent whole as the link broke is never sent again on another display, as it may have landed")
  func dropNotSentAgainElsewhere() async throws {
    let (link, host, close) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    let (again, hostAgain, closeAgain) = Link.memoryPair(viewer: viewerKey, host: hostKey)
    defer { closeAgain() }
    let (stage, _) = try await controlled(over: [link, again], by: host)
    let mac = PastingMac(host, holding: "old")
    stage.pane.events.dropped(1000, 2000, [.written("W")])
    await mac.took(1)
    stage.visit.send(.showDisplay(2))
    try await host.control.send(.streamStarted(StreamStarted(generation: 2, display: 2, width: 64, height: 64)))
    try await host.video.send(.picture())
    close()
    let macAgain = PastingMac(hostAgain, holding: "old")
    macAgain.landsAtOnce()
    _ = try await shown(by: hostAgain, streaming: 2)
    let why = ViewerWords.unanswered("Studio", "W.pdf")
    await eventually { stage.visit.shown?.chrome.transfer?.line == why || !macAgain.taken.isEmpty }
    await settle()
    #expect(macAgain.taken.isEmpty)
    #expect(stage.visit.shown?.chrome.transfer?.line == why)
    stage.visit.disconnect()
  }
}
