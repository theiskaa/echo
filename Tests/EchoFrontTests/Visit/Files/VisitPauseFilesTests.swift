import EchoLink
import EchoModel
import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoFront

/// What becomes of a visit's files as an iPhone's person leaves Echo for a moment, which pauses the visit, and comes
/// back, through a whole visit to a Mac played on the other end of two links in memory, one after the other.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct VisitPauseFilesTests {
  // A controlled visit to Studio showing its picture, with Studio's end of its link and of the next one it dials.
  private struct Bench {
    let visit: Visit
    let files: VisitFiles
    let mac: Link
    let macAgain: Link
    let clipboard: FakeClipboard
    let close: () -> Void
  }

  // The visits' waits, which pass only as a test moves it.
  private let clock = ManualClock()

  private func controlling() async throws -> Bench {
    let ((first, mac), (second, macAgain), close) = RecordedFront.studioPairs()
    let front = try await RecordedFront.home(
      paired: [RecordedFront.studio],
      dials: [.success(first), .success(second)]
    )
    front.arrives = true
    front.alone = .picture
    front.facts.here = .iPhone
    let visit = front.openStudio(on: clock)
    try await mac.letInWithPicture()
    await untilObserved { visit.shown?.chrome.hasPicture == true }
    visit.send(.control)
    return Bench(
      visit: visit,
      files: try #require(visit.files),
      mac: mac,
      macAgain: macAgain,
      clipboard: front.clipboard,
      close: close
    )
  }

  // Pauses the visit, and lets the paused link close once its last copy has had its time.
  private func pause(_ visit: Visit) async {
    let drained = visit.pause()
    await clock.until(asleep: LastCopyRule.copy)
    clock.advance(by: LastCopyRule.copy)
    await drained?.value
  }

  // Waits until the visit's files are as said, which the visit is drawn again for at each change.
  private func until(_ bench: Bench, _ files: (VisitFiles) -> Bool) async {
    await untilObserved { bench.visit.shown != nil && files(bench.files) }
  }

  // A key goes to Studio, held from there on, as while the person types.
  private func holdKey(in visit: Visit) throws {
    visit.input?.hold(true)
    visit.input?.input(.key(try #require(Key(code: 1, down: true, modifiers: []))))
  }

  // Drops `file` on the picture, and waits until Studio is offered it.
  private func offered(_ file: URL, in bench: Bench) async throws -> SideStream<FileMessage> {
    var streams = bench.mac.fileStreams()
      .makeAsyncIterator()
    bench.files.drop(x: 10, y: 10) { .files([file]) }
    let stream = try #require(await streams.next())
    guard case .offer = try await stream.next() else {
      throw LinkError.garbled
    }
    return stream
  }

  @Test(
    "a file on its way as Echo is left goes on from where it stopped once Echo is back, however soon",
    arguments: [false, true]
  )
  func goesOnOnceBack(atOnce: Bool) async throws {
    let bench = try await controlling()
    defer { bench.close() }
    let file = try VisitFiles.sampleFile()
    defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
    let stream = try await offered(file, in: bench)
    try await stream.send(.accept)
    await until(bench) { if case .sending = $0.transfer?.stage { true } else { false } }
    if atOnce {
      bench.visit.pause()
    } else {
      await pause(bench.visit)
      #expect(bench.visit.shown?.chrome.transfer?.line == ViewerWords.waitingForConnection)
    }
    var streams = bench.macAgain.fileStreams()
      .makeAsyncIterator()
    bench.visit.resume()
    try await bench.macAgain.letInWithPicture()
    let again = try #require(await streams.next())
    guard case .resume(let resume) = try await again.next() else {
      Issue.record("the file wasn't taken up")
      return
    }
    #expect(resume.offer.name == "Notes.txt")
    await again.end()
    bench.visit.disconnect()
  }

  @Test("files an app hands over while Echo is left go once Echo is back")
  func handedOverWhileLeft() async throws {
    let bench = try await controlling()
    defer { bench.close() }
    let file = try VisitFiles.sampleFile()
    let folder = file.deletingLastPathComponent()
    defer { try? FileManager.default.removeItem(at: folder) }
    let (handed, hand) = AsyncStream<HandedOver>.makeStream()
    bench.files.drop(x: 10, y: 10) {
      .promised(name: "Notes.txt", count: 1) {
        for await next in handed {
          return next
        }
        return nil
      }
    }
    await pause(bench.visit)
    hand.yield(HandedOver(files: [file], folder: folder, missed: 0))
    await until(bench) { $0.getting == nil }
    var streams = bench.macAgain.fileStreams()
      .makeAsyncIterator()
    bench.visit.resume()
    try await bench.macAgain.letInWithPicture()
    let stream = try #require(await streams.next())
    guard case .offer(let offer) = try await stream.next() else {
      Issue.record("the file wasn't offered")
      return
    }
    #expect(offer.name == "Notes.txt")
    await stream.end()
    bench.visit.disconnect()
  }

  @Test("files that failed still wait on their card, to be sent again, once Echo is back")
  func failedStaysOnItsCard() async throws {
    let bench = try await controlling()
    defer { bench.close() }
    let file = try VisitFiles.sampleFile()
    defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
    let stream = try await offered(file, in: bench)
    try await stream.send(.refuse(.locked))
    await stream.end()
    await untilObserved { bench.visit.shown?.chrome.transferAction == .sendAgain }
    await pause(bench.visit)
    bench.visit.resume()
    #expect(bench.visit.shown?.chrome.transferAction == .sendAgain)
    bench.visit.disconnect()
  }

  @Test("files to be placed that waited as Echo was left too long to keep control don't go, and the card says why")
  func controlGivenBack() async throws {
    let bench = try await controlling()
    defer { bench.close() }
    let file = try VisitFiles.sampleFile()
    defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
    // Offered and not yet taken, so it is offered afresh on the next link.
    _ = try await offered(file, in: bench)
    await pause(bench.visit)
    #expect(bench.visit.giveBackPaused())
    bench.visit.resume()
    try await bench.macAgain.letInWithPicture()
    let why = ViewerWords.notControlled("Studio")
    await untilObserved { bench.visit.shown?.chrome.transfer?.line == why }
    #expect(bench.visit.shown?.chrome.transfer?.line == why)
    bench.visit.disconnect()
  }

  @Test("files that still wait as a visit left for a while is closed are let go of")
  func closedWhileLeft() async throws {
    let bench = try await controlling()
    defer { bench.close() }
    let file = try VisitFiles.sampleFile()
    let folder = file.deletingLastPathComponent()
    let handedOver = HandedOver(files: [file], folder: folder, missed: 0)
    bench.files.drop(x: 10, y: 10) { .promised(name: "Notes.txt", count: 1) { handedOver } }
    await pause(bench.visit)
    #expect(FileManager.default.fileExists(atPath: folder.path))
    bench.visit.disconnect()
    #expect(!FileManager.default.fileExists(atPath: folder.path))
  }

  @Test("an offer that waited for Bring as Echo was left is gone without a word once Echo is back")
  func offerGoesUnsaid() async throws {
    let bench = try await controlling()
    defer { bench.close() }
    try holdKey(in: bench.visit)
    let offered = try #require(
      FilesOffered(id: 1, purpose: .pastedFiles, items: 1, bytes: BringRule.most + 1, name: "movie.mov")
    )
    try await bench.mac.control.send(.filesOffered(offered))
    await until(bench) { $0.shown.fetch?.stage == .asking }
    await pause(bench.visit)
    await until(bench) { $0.shown.fetch == nil }
    #expect(bench.visit.shown?.chrome.transfer == nil)
    bench.visit.disconnect()
  }

  @Test("a picture copied on the Mac once Echo is back lands on the clipboard, as before Echo was left")
  func pictureLandsOnceBack() async throws {
    let bench = try await controlling()
    defer { bench.close() }
    await pause(bench.visit)
    var streams = bench.macAgain.fileStreams()
      .makeAsyncIterator()
    bench.visit.resume()
    try await bench.macAgain.letInWithPicture()
    await untilObserved { bench.visit.shown?.chrome.mode == .controlling }
    try holdKey(in: bench.visit)
    // A picture copied just as the key is let go comes by itself.
    bench.visit.input?.hold(false)
    let offered = try SideStream<FileMessage>.offered(1, picture: .png)
    try await bench.macAgain.control.send(.filesOffered(offered))
    let stream = try #require(await streams.next())
    let end = try await stream.sendPicture(.png, as: offered)
    #expect(end == .landed(FileLanding(outcome: .onClipboard, name: "Picture.png")))
    #expect(bench.clipboard.placed.count == 1)
    bench.visit.disconnect()
  }

  @Test("the screen stays lit while a file is on its way, and no longer once it waits for the connection")
  func screenLitWhileSending() async throws {
    let bench = try await controlling()
    defer { bench.close() }
    #expect(!bench.visit.screenAwake)
    let file = try VisitFiles.sampleFile()
    defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
    _ = try await offered(file, in: bench)
    await until(bench) { $0.transfer != nil }
    #expect(bench.visit.screenAwake)
    await pause(bench.visit)
    #expect(!bench.visit.screenAwake)
    bench.visit.disconnect()
  }
}
