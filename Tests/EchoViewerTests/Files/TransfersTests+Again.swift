import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoViewer

extension TransfersTests {
  // Transfers that hold a drop that failed, and what they report.
  private static func holding() -> (Told<TransferReport>, Transfers) {
    let reports = Told<TransferReport>()
    let still = ManualClock()
    let transfers = Transfers(
      source: Self.tree().source,
      pause: { _ in },
      quiet: ManualClock.never,
      elapsed: still.elapsed(),
      holdsFailed: true,
      report: { reports.record($0) }
    )
    return (reports, transfers)
  }

  private static func drop(_ name: String, finished: Recorder<String>) -> FileDrop {
    FileDrop(files: [URL(filePath: "/d/\(name)")], x: 1, y: 2) { finished.record(name) }
  }

  // Turns the next transfer away on the shared Mac's end, as while it is locked.
  private static func refuse(_ stream: SideStream<FileMessage>?) async throws {
    let stream = try #require(stream)
    guard case .offer = try await stream.next() else {
      Issue.record("no offer came")
      return
    }
    try await stream.send(.refuse(.locked))
    await stream.end()
  }

  @Test("a drop a locked Mac refused is held with its files, and goes again as it was once asked to")
  func heldAndSentAgain() async throws {
    let (reports, transfers) = Self.holding()
    let finished = Recorder<String>()
    try await serving(transfers) { nextStream in
      transfers.add(Self.drop("a.txt", finished: finished))
      try await Self.refuse(await nextStream())
      await reports.until { reports.last?.stage == .ended(.refused(.locked)) }
      #expect(reports.last?.sendsAgain == true)
      #expect(finished.all.isEmpty)
      transfers.add(try #require(transfers.takeFailed()))
      #expect(try await Self.land(try #require(await nextStream()))?.name == "a.txt")
      let landed = TransferReport.Stage.ended(.landed(FileLanding(outcome: .saved, name: "a.txt")))
      await reports.until { reports.last?.stage == landed }
      #expect(reports.last?.sendsAgain == false)
    }
    #expect(finished.all == ["a.txt"])
    #expect(transfers.takeFailed() == nil)
  }

  @Test("a held drop's files are let go once another goes, once the person lets them go, and as the visit ends")
  func heldLetGo() async throws {
    let (reports, transfers) = Self.holding()
    let finished = Recorder<String>()
    try await serving(transfers) { nextStream in
      transfers.add(Self.drop("a.txt", finished: finished))
      try await Self.refuse(await nextStream())
      await reports.until { reports.last?.sendsAgain == true }
      transfers.add(Self.drop("b.txt", finished: finished))
      try await Self.refuse(await nextStream())
      await reports.until { reports.last?.name == "b.txt" && reports.last?.sendsAgain == true }
      #expect(finished.all == ["a.txt"])
      transfers.letGoFailed()
      #expect(finished.all == ["a.txt", "b.txt"])
      transfers.add(Self.drop("a.txt", finished: finished))
      try await Self.refuse(await nextStream())
      await reports.until { reports.last?.name == "a.txt" && reports.last?.sendsAgain == true }
    }
    transfers.close()
    #expect(finished.all == ["a.txt", "b.txt", "a.txt"])
  }

  @Test("a paste that failed is never held, as it would land late, nor is a drop where nothing asks to hold it")
  func neverHeld() async throws {
    let (reports, transfers) = Self.holding()
    let finished = Recorder<String>()
    try await serving(transfers) { nextStream in
      await Self.served(transfers)
      transfers.paste([URL(filePath: "/d/a.txt")]) { finished.record("a.txt") }
      try await Self.refuse(await nextStream())
      await reports.until { reports.last?.stage == .ended(.refused(.locked)) }
    }
    #expect(reports.last?.sendsAgain == false)
    #expect(finished.all == ["a.txt"])
    let (plainReports, plain) = Self.sending()
    try await serving(plain) { nextStream in
      plain.add(Self.drop("b.txt", finished: finished))
      try await Self.refuse(await nextStream())
      await plainReports.until { plainReports.last?.stage == .ended(.refused(.locked)) }
    }
    #expect(plainReports.last?.sendsAgain == false)
    #expect(finished.all == ["a.txt", "b.txt"])
  }

  @Test("only an end of which nothing landed, and which may pass, sends the files again")
  func endsThatSendAgain() {
    for end in [FileEnd.cut, .dropped, .notOpened, .refused(.locked), .refused(.cantUseFolder)] {
      #expect(end.sendsAgain)
    }
    let landed = FileEnd.landed(FileLanding(outcome: .saved, name: "a.txt"))
    for end in [landed, .unanswered, .failed(.cancelled), .failed(.couldntWrite), .refused(.noRoom), .displayChanged] {
      #expect(!end.sendsAgain)
    }
  }
}
