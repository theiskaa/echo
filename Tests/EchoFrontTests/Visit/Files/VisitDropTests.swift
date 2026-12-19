import EchoLink
import EchoModel
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoFront

/// Files dragged and dropped on a visit's picture: taken only where input reaches the Mac, and read only once taken.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct VisitDropTests {
  // The visits' waits, which pass only as a test moves it.
  private let clock = ManualClock()
  private let homeKey = KeyHash.sample("Home")
  private let studioKey = KeyHash.sample("Studio")

  private var studio: PairedMac {
    PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
  }

  // A dial nobody answers, until its visit gives it up.
  private let unanswered: ViewerSession.Dial = { _, name, _, _, limit throws(LinkError) in
    try? await ManualClock.never(limit)
    throw .unreachable(name)
  }

  // A visit to Studio showing its picture, controlled, with its files, and the way to close its link; a dial after the
  // first is never answered, so a closed link leaves it reconnecting.
  private func controlling() async throws -> (Visit, VisitFiles, close: @Sendable () -> Void) {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let dials = Recorder<Int>()
    let dial: ViewerSession.Dial = { [unanswered] address, name, identity, key, limit throws(LinkError) in
      dials.record(1)
      guard dials.all.count > 1 else {
        return link
      }
      return try await unanswered(address, name, identity, key, limit)
    }
    let front = try await RecordedFront.home(paired: [studio], dial: dial)
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.letInWithPicture()
    await eventually { visit.shown?.chrome.hasPicture == true }
    visit.send(.control)
    return (visit, try #require(visit.files), close)
  }

  // Whether a drop on the picture now was read, as a drop the picture takes is; it reads nothing to send.
  private func readsDrop(_ files: VisitFiles) -> Bool {
    var read = false
    files.drop(x: 10, y: 10) {
      read = true
      return nil
    }
    return read
  }

  // A folder holding one file, as an app hands promised files over into one.
  private func handedOver() throws -> HandedOver {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let file = folder.appending(path: "Notes.txt")
    let notes = Data("notes".utf8)
    try notes.write(to: file)
    return HandedOver(files: [file], folder: folder, missed: 0)
  }

  // Drops a promised file on the picture, which the app hands over only as `hand` yields.
  private func dropPromised(on files: VisitFiles) -> AsyncStream<HandedOver?>.Continuation {
    let (handed, hand) = AsyncStream<HandedOver?>.makeStream()
    files.drop(x: 10, y: 10) {
      .promised(name: "Notes.txt", count: 1) {
        for await next in handed {
          return next
        }
        return nil
      }
    }
    return hand
  }

  // A file named `name` on this device, in a folder of its own.
  private func file(_ name: String) throws -> URL {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let file = folder.appending(path: name)
    try Data("notes".utf8)
      .write(to: file)
    return file
  }

  private func exists(_ folder: URL) -> Bool {
    FileManager.default.fileExists(atPath: folder.path(percentEncoded: false))
  }

  @Test(
    "files dropped on a picture being controlled are taken, read and sent, though the window isn't key",
    .enabled(if: Frame.pictureDecodes)
  )
  func takenWhereInputReaches() async throws {
    let (visit, files, close) = try await controlling()
    defer { close() }
    visit.keyChanged(false)
    #expect(files.drag(over: true))
    #expect(visit.shown?.chrome.dropping == true)
    let file = try handedOver()
    defer { try? FileManager.default.removeItem(at: file.folder) }
    var read = 0
    files.drop(x: 10, y: 10) {
      read += 1
      return .files(file.files)
    }
    #expect(read == 1)
    await eventually { visit.shown?.chrome.transfer != nil }
    #expect(visit.shown?.chrome.transfer != nil)
    visit.disconnect()
  }

  @Test(
    "files dropped while only watching, or while something covers the picture, are refused before anything is read",
    .enabled(if: Frame.pictureDecodes)
  )
  func refusedWatchingOrCovered() async throws {
    let (visit, files, close) = try await controlling()
    defer { close() }
    visit.send(.watch)
    #expect(!files.drag(over: true))
    #expect(!readsDrop(files))
    visit.send(.control)
    visit.cover(true)
    #expect(!files.drag(over: true))
    #expect(!readsDrop(files))
    visit.cover(false)
    #expect(files.drag(over: true))
    #expect(readsDrop(files))
    visit.disconnect()
  }

  @Test(
    "files dropped while the picture is paused, or reconnecting, are refused before anything is read",
    .enabled(if: Frame.pictureDecodes)
  )
  func refusedPausedOrReconnecting() async throws {
    let (visit, files, close) = try await controlling()
    close()
    await eventually { visit.shown?.chrome.status == ViewerWords.reconnectingState }
    #expect(visit.shown?.chrome.reconnecting == nil)
    #expect(visit.shown?.chrome.controlReturns == true)
    #expect(!files.drag(over: true))
    #expect(!readsDrop(files))
    await eventually { clock.sleeping == 2 }
    clock.advance(by: VisitWait.reconnectingChip)
    await eventually { visit.shown?.chrome.reconnecting == ViewerWords.reconnecting }
    #expect(!files.drag(over: true))
    #expect(!readsDrop(files))
    visit.disconnect()
  }

  @Test(
    "promised files handed over once control was given back, or the picture covered, are let go and never sent",
    .enabled(if: Frame.pictureDecodes)
  )
  func promisedRefusedAfterAChange() async throws {
    let (visit, files, close) = try await controlling()
    defer { close() }
    let changes: [(Visit) -> Void] = [{ $0.send(.watch) }, { $0.cover(true) }]
    for change in changes {
      let hand = dropPromised(on: files)
      await eventually { visit.shown?.chrome.transfer != nil }
      change(visit)
      let file = try handedOver()
      hand.yield(file)
      await eventually { !exists(file.folder) }
      #expect(!exists(file.folder))
      #expect(visit.shown?.chrome.transfer == nil)
      visit.cover(false)
      visit.send(.control)
    }
    let hand = dropPromised(on: files)
    let file = try handedOver()
    defer { try? FileManager.default.removeItem(at: file.folder) }
    hand.yield(file)
    let getting = ViewerWords.getting("Notes.txt")
    await eventually { visit.shown?.chrome.transfer.map { $0.line != getting } == true }
    #expect(exists(file.folder))
    #expect(visit.shown?.chrome.transfer.map { $0.line != getting } == true)
    visit.disconnect()
  }

  @Test(
    "promised files still being handed over as the visit ends are no longer waited for",
    .enabled(if: Frame.pictureDecodes)
  )
  func promisedStopAsTheVisitEnds() async throws {
    let (visit, files, close) = try await controlling()
    defer { close() }
    let (handed, hand) = AsyncStream<Void>.makeStream()
    let (stops, stopped) = AsyncStream<Bool>.makeStream()
    files.drop(x: 10, y: 10) {
      .promised(name: "Notes.txt", count: 1) {
        for await _ in handed {
          break
        }
        stopped.yield(Task.isCancelled)
        return nil
      }
    }
    visit.disconnect()
    hand.yield()
    var told = stops.makeAsyncIterator()
    #expect(await told.next() == true)
  }

  @Test(
    "promised files handed over once another display came on screen are let go, and the card says to drop them again",
    .enabled(if: Frame.pictureDecodes)
  )
  func promisedRefusedOnAnotherDisplay() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.welcome()
    let displays = [1, 2].map { id in
      DisplayInfo(id: id, name: "", pixelWidth: 64, pixelHeight: 64, pointWidth: 32, pointHeight: 32)
    }
    try await mac.control.send(.displays(Displays(firstOf: displays)))
    try await mac.control.send(.streamStarted(StreamStarted(generation: 1, display: 1, width: 64, height: 64)))
    try await mac.video.send(.picture())
    await eventually { visit.shown?.chrome.hasPicture == true }
    visit.send(.control)
    let files = try #require(visit.files)
    let hand = dropPromised(on: files)
    await eventually { visit.shown?.chrome.transfer != nil }
    visit.send(.showDisplay(2))
    #expect(!files.drag(over: true))
    let file = try handedOver()
    hand.yield(file)
    await eventually { !exists(file.folder) }
    #expect(!exists(file.folder))
    let why = ViewerWords.displayChanged("Notes.txt")
    await eventually { visit.shown?.chrome.transfer?.line == why }
    #expect(visit.shown?.chrome.transfer?.line == why)
    visit.disconnect()
  }

  @Test(
    "files dropped while controlling that wait their turn never go once the person chose Watch, even with Control again",
    .enabled(if: Frame.pictureDecodes)
  )
  func waitingDropStopsAtWatch() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.letInWithPicture()
    await untilObserved { visit.shown?.chrome.hasPicture == true }
    visit.send(.control)
    let files = try #require(visit.files)
    var streams = mac.fileStreams()
      .makeAsyncIterator()
    let first = try file("One.txt")
    let second = try file("Two.txt")
    defer {
      try? FileManager.default.removeItem(at: first.deletingLastPathComponent())
      try? FileManager.default.removeItem(at: second.deletingLastPathComponent())
    }
    files.drop(x: 10, y: 10) { .files([first]) }
    files.drop(x: 10, y: 10) { .files([second]) }
    let stream = try #require(await streams.next())
    guard case .offer = try await stream.next() else {
      Issue.record("the first drop wasn't offered")
      return
    }
    visit.send(.watch)
    visit.send(.control)
    try await stream.send(.refuse(.noRoom))
    await stream.end()
    let cancelled = TransferReport.Stage.ended(.failed(.cancelled))
    await untilObserved {
      visit.shown != nil && files.transfer?.name == "Two.txt" && files.transfer?.stage == cancelled
    }
    #expect(files.transfer?.name == "Two.txt" && files.transfer?.stage == cancelled)
    visit.disconnect()
  }
}
