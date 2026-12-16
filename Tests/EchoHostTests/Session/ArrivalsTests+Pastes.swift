import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost

extension ArrivalsTests {
  @Test("pasted files go to Echo's own folder and onto the clipboard, never to Downloads")
  func pastedFiles() async throws {
    let hands = FakeHands()
    let landing = FakeLanding()
    let heard = Recorder<String>()
    let end = try await drop(
      ["/d/report.pdf"],
      from: Self.tree().source,
      as: .pastedFiles,
      hands: hands,
      landing: landing,
      arrived: { name, count in heard.record("\(name) \(count)") }
    )
    #expect(end == .landed(FileLanding(outcome: .onClipboard, name: "report.pdf")))
    #expect(landing.kept.withLock { $0 } == [[URL(filePath: "/arriving/report.pdf")]])
    #expect(hands.pasted.withLock { $0 } == [.files([URL(filePath: "/kept/report.pdf")])])
    #expect(hands.drops.withLock { $0.isEmpty })
    #expect(landing.saved.withLock { $0.isEmpty } && landing.revealed.withLock { $0.isEmpty })
    #expect(heard.all == ["report.pdf 1"])
  }

  @Test("a pasted picture goes onto the clipboard from memory: nothing is written, and the banner stays as it was")
  func pastedPicture() async throws {
    let hands = FakeHands()
    let landing = FakeLanding()
    let heard = Recorder<String>()
    let png = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]) + Data("picture".utf8)
    let end = try await drop(
      ["/Picture.png"],
      from: .bytes(png, at: URL(filePath: "/Picture.png")),
      as: .pastedPicture,
      hands: hands,
      landing: landing,
      arrived: { name, count in heard.record("\(name) \(count)") }
    )
    #expect(end == .landed(FileLanding(outcome: .onClipboard, name: "Picture.png")))
    #expect(hands.pasted.withLock { $0 } == [.picture(png)])
    #expect(landing.tree.paths.isEmpty)
    #expect(landing.kept.withLock { $0.isEmpty })
    #expect(heard.all.isEmpty)
  }

  @Test("a paste the clipboard won't take fails, and the viewer hears so")
  func pasteNotTaken() async throws {
    let hands = FakeHands()
    hands.takesPastes.withLock { $0 = false }
    let end = try await drop(
      ["/d/report.pdf"],
      from: Self.tree().source,
      as: .pastedFiles,
      hands: hands,
      landing: FakeLanding()
    )
    #expect(end == .failed(.couldntWrite))
  }

  @Test("a pasted picture that isn't a PNG fails, and nothing goes on the clipboard")
  func pastedNotPicture() async throws {
    let hands = FakeHands()
    let end = try await drop(
      ["/Picture.png"],
      from: .bytes(Data("not a picture".utf8), at: URL(filePath: "/Picture.png")),
      as: .pastedPicture,
      hands: hands,
      landing: FakeLanding()
    )
    #expect(end == .failed(.badEntry))
    #expect(hands.pasted.withLock { $0.isEmpty })
  }

  @Test("a paste that arrives once this Mac locked leaves nothing there, and doesn't touch the clipboard")
  func pasteControlLost() async throws {
    let hands = FakeHands()
    let landing = FakeLanding()
    let end = try await drop(
      ["/d/report.pdf"],
      from: Self.tree().source,
      as: .pastedFiles,
      hands: hands,
      landing: landing,
      during: { viewer in
        hands.lock(true)
        // The session has heard the lock once its notice comes.
        while try await viewer.control.receive() != .notice(.locked) {}
      }
    )
    #expect(end == .failed(.cancelled))
    #expect(hands.pasted.withLock { $0.isEmpty })
    #expect(landing.tree.paths.isEmpty)
    #expect(landing.kept.withLock { $0.isEmpty })
  }

  @Test("a paste that arrives once the session's tasks ended never goes on the clipboard, as a newer copy may be there")
  func pasteAfterClose() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands()
    let gate = InputGate(true)
    let arrivals = Arrivals(
      viewer: keys.viewer,
      keeper: HeldTransfers(pause: ManualClock.never, discard: { $0.discard() }),
      landing: FakeLanding().landing,
      posting: hands.posting,
      gate: gate,
      arrived: { _, _ in },
      elapsed: { .zero }
    )
    let (arriving, arrive) = AsyncStream<(SideStream<FileMessage>, Arrivals.Opening)>.makeStream()
    let streams = host.fileStreams()
    async let taken: Void = arrivals.take(arriving)
    let source = Self.tree().source
    let walk = FileWalk([URL(filePath: "/d/report.pdf")], source: source)
    let offer = try #require(
      FileOffer(purpose: .pastedFiles, items: UInt32(walk.items.count), bytes: walk.bytes, name: "report.pdf")
    )
    let stream = try await viewer.openFileStream()
    // Handed to the paste's taker as the session's door hands it on, once its offer is read.
    async let sorted: Void = {
      for await arrived in streams {
        if case .offer(let offer) = try? await arrived.next() {
          arrive.yield((arrived, .offer(offer)))
        }
        arrive.finish()
        return
      }
    }()
    // The session's tasks end while the paste is still arriving.
    let end = await FileSending.send(
      walk,
      as: offer,
      on: stream,
      source: source,
      pace: Self.pace(once: { _ in gate.close() }, viewer),
      cancelling: { _ in },
      lingering: Self.never,
      progress: { _ in }
    )
    #expect(end == .failed(.cancelled))
    #expect(hands.pasted.withLock { $0.isEmpty })
    await stream.end()
    close()
    _ = await sorted
    _ = await taken
  }
}
