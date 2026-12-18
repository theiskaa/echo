import EchoLink
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoViewer

extension TransfersTests {
  // The offer the shared Mac's end reads for what `send` hands the transfers, while it keeps files sent so or not,
  // and the card that says how it ended once the shared Mac said it saved them.
  private func offered(
    keeps: Bool,
    _ send: (Transfers) -> Void
  ) async throws -> (offer: FileOffer?, card: TransferReport?) {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let reports = Told<TransferReport>()
    let transfers = Transfers(source: Self.tree().source, pause: { _ in }, report: { reports.record($0) })
    transfers.otherMacKeeps(keeps)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let serving = Task { await transfers.serve(viewer) }
    await eventually { transfers.isServing }
    send(transfers)
    let offer = try await Self.land(try #require(await streams.next()))
    await reports.until { if case .ended = reports.last?.stage { true } else { false } }
    close()
    serving.cancel()
    await serving.value
    return (offer, reports.last)
  }

  private static func asked(_ kept: Bool) -> FileDrop {
    var drop = FileDrop(files: [URL(filePath: "/d/b.txt")], x: 1, y: 2)
    drop.kept = kept
    return drop
  }

  @Test("files sent or pasted to be kept go so, at no place, to a Mac that keeps them, and their card says so")
  func keptToNewMac() async throws {
    let sent = try await offered(keeps: true) { $0.add(Self.asked(true)) }
    #expect(sent.offer?.purpose == .kept && sent.offer?.x == 0 && sent.offer?.y == 0)
    #expect(sent.card?.purpose == .kept && sent.card?.keepAsked == true)
    let pasted = try await offered(keeps: true) { $0.paste([URL(filePath: "/d/b.txt")], kept: true) }
    #expect(pasted.offer?.purpose == .kept)
  }

  @Test("files sent or pasted to be kept go as they would without the ask to a Mac that never said it keeps them")
  func placedOnOlderMac() async throws {
    let sent = try await offered(keeps: false) { $0.add(Self.asked(true)) }
    #expect(sent.offer?.purpose == .dropped && sent.offer?.x == 1 && sent.offer?.y == 2)
    #expect(sent.card?.purpose == .dropped && sent.card?.keepAsked == true)
    let pasted = try await offered(keeps: false) { $0.paste([URL(filePath: "/d/b.txt")], kept: true) }
    #expect(pasted.offer?.purpose == .pastedFiles)
  }

  @Test("files not asked to be kept are placed as ever, even on a Mac that keeps them")
  func placedWhenNotAsked() async throws {
    let sent = try await offered(keeps: true) { $0.add(Self.asked(false)) }
    #expect(sent.offer?.purpose == .dropped && sent.offer?.x == 1)
    let pasted = try await offered(keeps: true) { $0.paste([URL(filePath: "/d/b.txt")]) }
    #expect(pasted.offer?.purpose == .pastedFiles)
  }
}

extension TransfersTests {
  private static func saved() -> FileDrop {
    var drop = FileDrop(files: [URL(filePath: "/d/b.txt")], x: 0, y: 0)
    drop.placesNever = true
    return drop
  }

  @Test("files sent to be saved never go to a Mac that doesn't keep them, as they would be placed there instead")
  func savedRefusedOnOlderMac() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let reports = Told<TransferReport>()
    let transfers = Transfers(source: Self.tree().source, pause: { _ in }, report: { reports.record($0) })
    transfers.otherMacKeeps(false)
    let streams = Recorder<Int>()
    let listening = Task {
      for await _ in host.fileStreams() {
        streams.record(1)
      }
    }
    // A drop waits for the session that serves it, so it is added before that begins.
    transfers.add(Self.saved())
    let serving = Task { await transfers.serve(viewer) }
    await reports.until { Self.ended(reports)["b.txt"] != nil }
    #expect(Self.ended(reports)["b.txt"] == .notKept)
    #expect(streams.all.isEmpty)
    close()
    serving.cancel()
    listening.cancel()
    await serving.value
  }

  @Test("files sent to be saved go so to a Mac that keeps them, before the display it shows is known")
  func savedGoesBeforeTheDisplay() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let reports = Told<TransferReport>()
    let transfers = Transfers(
      source: Self.tree().source,
      pause: { _ in },
      quiet: { _ in },
      elapsed: { .zero },
      awaitsDisplay: true,
      report: { reports.record($0) }
    )
    transfers.otherMacKeeps(true)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    // A drop waits for the session that serves it, so it is added before that begins.
    transfers.add(Self.saved())
    let serving = Task { await transfers.serve(viewer) }
    let stream = try #require(await streams.next())
    guard case .offer(let offer) = try await stream.next() else {
      Issue.record("nothing was offered")
      return
    }
    #expect(offer.purpose == .kept && offer.x == 0 && offer.y == 0)
    await stream.end()
    close()
    serving.cancel()
    await serving.value
  }
}
