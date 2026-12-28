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

  // A visit to Studio showing its picture, controlled, with its files, and the way to close its link; a dial after the
  // first is never answered, so a closed link leaves it reconnecting.
  private func controlling() async throws -> (Visit, VisitFiles, close: @Sendable () -> Void) {
    let (link, mac, close) = RecordedFront.studioPair()
    let front = try await RecordedFront.pairedOnce(over: link)
    let visit = front.openStudio(on: clock)
    try await mac.letInWithPicture()
    await eventually { visit.shown?.chrome.hasPicture == true }
    visit.send(.control)
    return (visit, try #require(visit.files), close)
  }

  // A folder holding one file, as an app hands promised files over into one.
  private func handedOver() throws -> HandedOver {
    let file = try VisitFiles.sampleFile()
    return HandedOver(files: [file], folder: file.deletingLastPathComponent(), missed: 0)
  }

  // Drops a promised file on the picture, which the app hands over only as `hand` yields.
  private func dropPromised(
    on files: VisitFiles,
    named name: String = "Notes.txt"
  ) -> AsyncStream<HandedOver?>.Continuation {
    let (handed, hand) = AsyncStream<HandedOver?>.makeStream()
    files.drop(x: 10, y: 10) {
      .promised(name: name, count: 1) {
        for await next in handed {
          return next
        }
        return nil
      }
    }
    return hand
  }

  private func exists(_ folder: URL) -> Bool {
    FileManager.default.fileExists(atPath: folder.path(percentEncoded: false))
  }

  @Test("files dropped on a picture being controlled are taken, read and sent, though the window isn't key")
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

  @Test("files dropped while only watching, or while something covers the picture, are refused before anything is read")
  func refusedWatchingOrCovered() async throws {
    let (visit, files, close) = try await controlling()
    defer { close() }
    visit.send(.watch)
    #expect(!files.drag(over: true))
    #expect(!files.readsDrop())
    visit.send(.control)
    visit.cover(true)
    #expect(!files.drag(over: true))
    #expect(!files.readsDrop())
    visit.cover(false)
    #expect(files.drag(over: true))
    #expect(files.readsDrop())
    visit.disconnect()
  }

  @Test("files dropped while the picture is paused, or reconnecting, are refused before anything is read")
  func refusedPausedOrReconnecting() async throws {
    let (visit, files, close) = try await controlling()
    close()
    await eventually { visit.shown?.chrome.status == ViewerWords.reconnectingState }
    #expect(visit.shown?.chrome.reconnecting == nil)
    #expect(visit.shown?.chrome.controlReturns == true)
    #expect(!files.drag(over: true))
    #expect(!files.readsDrop())
    await eventually { clock.sleeping == 2 }
    clock.advance(by: VisitWait.reconnectingChip)
    await eventually { visit.shown?.chrome.reconnecting == ViewerWords.reconnecting }
    #expect(!files.drag(over: true))
    #expect(!files.readsDrop())
    visit.disconnect()
  }

  @Test("promised files handed over once control was given back, or the picture covered, are let go and never sent")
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

  @Test("a promised drop still coming stays on the card as a later one fails, and why it failed shows after it")
  func promisedStillComing() async throws {
    let (visit, files, close) = try await controlling()
    defer { close() }
    visit.keyChanged(true)
    let first = dropPromised(on: files, named: "First.txt")
    let second = dropPromised(on: files, named: "Second.txt")
    #expect(visit.shown?.chrome.transfer?.line == ViewerWords.getting("Second.txt"))
    second.yield(nil)
    await untilObserved { visit.shown?.chrome.transfer?.line == ViewerWords.getting("First.txt") }
    clock.advance(by: Visit.passingNote)
    // Let go of once handed over, so no card of its own takes the place of the other's.
    visit.send(.watch)
    first.yield(try handedOver())
    await untilObserved { visit.shown?.chrome.transfer?.line == ViewerWords.couldntRead("Second.txt") }
    #expect(visit.shown?.chrome.transfer?.line == ViewerWords.couldntRead("Second.txt"))
    visit.disconnect()
  }

  @Test("promised files handed over while the picture is paused are kept, and go once the link is back")
  func promisedWaitForTheLink() async throws {
    let (first, mac, closeFirst) = RecordedFront.studioPair()
    let (second, macAgain, closeSecond) = RecordedFront.studioPair()
    defer { closeSecond() }
    let front = try await RecordedFront.home(
      paired: [RecordedFront.studio],
      dials: [.success(first), .success(second)]
    )
    let visit = front.openStudio(on: clock)
    try await mac.letInWithPicture()
    await untilObserved { visit.shown?.chrome.hasPicture == true }
    visit.send(.control)
    let files = try #require(visit.files)
    let hand = dropPromised(on: files)
    closeFirst()
    await untilObserved { visit.shown?.chrome.status == ViewerWords.reconnectingState }
    let file = try handedOver()
    defer { try? FileManager.default.removeItem(at: file.folder) }
    hand.yield(file)
    await untilObserved { visit.shown != nil && files.getting == nil }
    #expect(exists(file.folder))
    var streams = macAgain.fileStreams()
      .makeAsyncIterator()
    try await macAgain.letInWithPicture()
    let stream = try #require(await streams.next())
    guard case .offer(let offer) = try await stream.next() else {
      Issue.record("the file wasn't offered")
      return
    }
    #expect(offer.name == "Notes.txt")
    await stream.end()
    visit.disconnect()
  }

  @Test("promised files still being handed over as the visit ends are no longer waited for")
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
    "promised files handed over once another display came on screen are let go, and the card says to drop them again"
  )
  func promisedRefusedOnAnotherDisplay() async throws {
    let (link, mac, close) = RecordedFront.studioPair()
    defer { close() }
    let front = try await RecordedFront.paired(over: link)
    let visit = front.openStudio(on: clock)
    try await mac.welcome()
    let displays = [1, 2].map { id in
      DisplayInfo.retina(id: id, name: "", width: 32, height: 32)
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
    let why = ViewerWords.displayChanged("Notes.txt", count: 1)
    await eventually { visit.shown?.chrome.transfer?.line == why }
    #expect(visit.shown?.chrome.transfer?.line == why)
    visit.disconnect()
  }

  @Test(
    "files dropped while controlling that wait their turn never go once the person chose Watch, even with Control again"
  )
  func waitingDropStopsAtWatch() async throws {
    let (link, mac, close) = RecordedFront.studioPair()
    defer { close() }
    let front = try await RecordedFront.paired(over: link)
    let visit = front.openStudio(on: clock)
    try await mac.letInWithPicture()
    await untilObserved { visit.shown?.chrome.hasPicture == true }
    visit.send(.control)
    let files = try #require(visit.files)
    var streams = mac.fileStreams()
      .makeAsyncIterator()
    let first = try VisitFiles.sampleFile("One.txt")
    let second = try VisitFiles.sampleFile("Two.txt")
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
    let notControlled = TransferReport.Stage.ended(.notControlled)
    await untilObserved {
      visit.shown != nil && files.transfer?.name == "Two.txt" && files.transfer?.stage == notControlled
    }
    #expect(files.transfer?.name == "Two.txt" && files.transfer?.stage == notControlled)
    visit.disconnect()
  }
}
