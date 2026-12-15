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
    _ = await transfers.paste([URL(filePath: "/d/b.txt")])
    #expect(Self.ended(reports) == ["b.txt": .dropped])
  }

  @Test("a paste goes as a paste of a picture, read from memory, and its ⌘V follows it onto the clipboard in time")
  func pasteInTime() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let reports = Told<TransferReport>()
    let transfers = Transfers(source: Self.tree().source, pause: Self.pause(on: ManualClock())) { reports.record($0) }
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let serving = Task { await transfers.serve(viewer) }
    await Self.served(transfers)
    async let step = transfers.paste(picture: Data("png".utf8), named: "Picture.png")
    let offer = try await Self.land(try #require(await streams.next()), as: .onClipboard)
    #expect(offer?.purpose == .pastedPicture && offer?.bytes == 3)
    #expect(await step == .paste)
    await reports.until { if case .ended = reports.last?.stage { true } else { false } }
    let before = reports.all.dropLast()
    #expect(before.allSatisfy { $0.hold?.isHolding == true })
    #expect(reports.last?.hold?.step == .paste)
    close()
    serving.cancel()
    await serving.value
  }

  @Test("a paste whose patience runs out lets its input go, shows from then, and lands as late")
  func pasteLate() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let reports = Told<TransferReport>()
    let clock = ManualClock()
    let transfers = Transfers(source: Self.tree().source, pause: Self.pause(on: clock)) { reports.record($0) }
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let serving = Task { await transfers.serve(viewer) }
    await Self.served(transfers)
    let step = Task { await transfers.paste([URL(filePath: "/d/b.txt")]) }
    let offer = try await Self.land(try #require(await streams.next()), as: .onClipboard) {
      await eventually { clock.sleeping == 1 }
      clock.advance(by: PasteHold.patience)
      #expect(await step.value == .late)
    }
    #expect(offer?.purpose == .pastedFiles)
    await reports.until { if case .ended = reports.last?.stage { true } else { false } }
    let going = reports.all.filter { report in
      if case .ended = report.stage { false } else { report.hold?.isLate == true }
    }
    #expect(!going.isEmpty)
    #expect(reports.last?.hold?.isLate == true)
    close()
    serving.cancel()
    await serving.value
  }
}
