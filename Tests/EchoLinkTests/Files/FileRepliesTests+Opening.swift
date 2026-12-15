import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoLink

// How a send opens, fresh or taken up, and how one cancelled before its answer ends.
extension FileRepliesTests {
  @Test("a fresh send opens with its offer alone, and a cancel before the answer tells the receiver and ends it")
  func freshOpening() async throws {
    let (walk, offer) = try Self.offer(Self.small)
    let sent = Recorder<FileMessage>()
    let (held, _) = AsyncStream<Void>.makeStream()
    let stream = Self.receiver([], leading: 1, held: held, sent: sent, bytes: Recorder())
    let cancels = Recorder<@Sendable () -> Void>()
    async let end = FileSending.send(
      walk,
      as: offer,
      on: stream,
      source: Self.small.source,
      pace: Self.pace,
      cancelling: cancels.record,
      lingering: Self.never,
      progress: { _ in }
    )
    await eventually { sent.all == [.offer(offer)] }
    let cancel = try #require(cancels.last)
    cancel()
    #expect(await end == .failed(.cancelled))
    #expect(sent.all == [.offer(offer), .failed(.cancelled)])
  }

  @Test("a resume opens with nothing of its own, and a cancel before the answer tells the receiver and ends it")
  func resumeOpening() async throws {
    let (walk, offer) = try Self.offer(Self.small)
    let sent = Recorder<FileMessage>()
    let (held, _) = AsyncStream<Void>.makeStream()
    let reading = Recorder<Int>()
    let stream = Self.receiver([], leading: 1, held: held, sent: sent, bytes: Recorder(), reading: reading)
    let cancels = Recorder<@Sendable () -> Void>()
    async let end = FileSending.resume(
      walk,
      as: FileResume(offer: offer),
      on: stream,
      source: Self.small.source,
      pace: Self.pace,
      cancelling: cancels.record,
      lingering: Self.never,
      progress: { _ in }
    )
    await eventually { !reading.all.isEmpty }
    #expect(sent.all.isEmpty)
    let cancel = try #require(cancels.last)
    cancel()
    #expect(await end == .failed(.cancelled))
    #expect(sent.all == [.failed(.cancelled)])
  }

  @Test("once taken, fresh or resumed, a send reads its stream with one reader at a time and lands")
  func oneReader() async throws {
    let (walk, offer) = try Self.offer(Self.small)
    let digest = try #require(FilePrefix.digest(of: .bytes(Data()), count: 0))
    let held = FileHeld(item: 0, offset: 0, digest: digest)
    for (resumed, opening) in [(false, FileMessage.accept), (true, .held(held))] {
      let sent = Recorder<FileMessage>()
      let (gate, open) = AsyncStream<Void>.makeStream()
      let reading = Recorder<Int>()
      let stream = Self.receiver(
        [.message(opening), .message(Self.landed)],
        leading: 1,
        held: gate,
        sent: sent,
        bytes: Recorder(),
        reading: reading
      )
      async let end = Self.open(walk, offer, resumed: resumed, on: stream)
      await eventually { sent.last == .done }
      open.yield()
      #expect(await end == .landed(FileLanding(outcome: .saved, name: "a")))
      #expect(reading.all.allSatisfy { $0 == 1 })
      let opened: [FileMessage] = resumed ? [.from(FileFrom(offset: 0))] : [.offer(offer)]
      #expect(Array(sent.all.prefix(1)) == opened)
    }
  }

  // Sends the walk on a stream that took it, fresh or taken up, with no wait for the receiver once it is over.
  private static func open(
    _ walk: FileWalk,
    _ offer: FileOffer,
    resumed: Bool,
    on stream: SideStream<FileMessage>
  ) async -> FileEnd {
    guard resumed else {
      return await FileSending.send(
        walk,
        as: offer,
        on: stream,
        source: small.source,
        pace: pace,
        cancelling: { _ in },
        lingering: {},
        progress: { _ in }
      )
    }
    return await FileSending.resume(
      walk,
      as: FileResume(offer: offer),
      on: stream,
      source: small.source,
      pace: pace,
      cancelling: { _ in },
      lingering: {},
      progress: { _ in }
    )
  }
}
