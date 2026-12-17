import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoViewer

extension TransfersTests {
  // Waits until the session serves: a paste made before fails at once, as it would land late, and no stream opens.
  private static func served(_ transfers: Transfers) async {
    await eventually { transfers.isServing }
  }

  @Test("a paste made while no session serves fails at once, as it would land late")
  func pastesFail() async throws {
    let reports = Told<TransferReport>()
    let transfers = Transfers(source: Self.tree().source, pause: { _ in }, report: { reports.record($0) })
    transfers.paste([URL(filePath: "/d/b.txt")])
    #expect(Self.ended(reports) == ["b.txt": .dropped])
  }

  @Test("a paste goes as a paste of a picture, read from memory, and ends pasted once the other Mac says so")
  func pastePasted() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let reports = Told<TransferReport>()
    let transfers = Transfers(source: Self.tree().source, pause: { _ in }, report: { reports.record($0) })
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let serving = Task { await transfers.serve(viewer) }
    await Self.served(transfers)
    transfers.paste(picture: Data("png".utf8), named: "Picture.png", number: 7)
    let offer = try await Self.land(try #require(await streams.next()), as: .onClipboard)
    #expect(offer?.purpose == .pastedPicture && offer?.bytes == 3)
    await reports.until { if case .ended = reports.last?.stage { true } else { false } }
    #expect(reports.all.allSatisfy { $0.paste == 7 })
    #expect(reports.last?.stage == .ended(.landed(FileLanding(outcome: .onClipboard, name: "Picture.png"))))
    close()
    serving.cancel()
    await serving.value
  }

  @Test("dropping the pastes fails one waiting behind a drop at once, never offered, while the drop goes on")
  func pastesDropped() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let reports = Told<TransferReport>()
    let transfers = Transfers(source: Self.tree().source, pause: { _ in }, report: { reports.record($0) })
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let serving = Task { await transfers.serve(viewer) }
    await Self.served(transfers)
    transfers.add(FileDrop(files: [URL(filePath: "/d/a.txt")], x: 1, y: 2))
    let first = try #require(await streams.next())
    let finished = Recorder<Void>()
    transfers.paste([URL(filePath: "/d/b.txt")]) { finished.record(()) }
    await reports.until { reports.last?.waiting == 1 }
    transfers.dropPastes()
    #expect(finished.all.count == 1)
    #expect(try await Self.land(first)?.name == "a.txt")
    await reports.until { if case .ended = reports.last?.stage { true } else { false } }
    let ends = Self.ended(reports)
    #expect(ends["a.txt"] == .landed(FileLanding(outcome: .saved, name: "a.txt")))
    #expect(ends["b.txt"] == .failed(.cancelled))
    close()
    serving.cancel()
    await serving.value
  }
}
