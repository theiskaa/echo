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
