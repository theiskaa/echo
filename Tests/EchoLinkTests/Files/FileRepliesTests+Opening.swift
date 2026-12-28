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
    let finishes = Recorder<Int>()
    let (held, _) = AsyncStream<Void>.makeStream()
    let stream = Self.receiver([], leading: 1, held: held, sent: sent, bytes: Recorder(), finishes: finishes)
    let cancels = Recorder<@Sendable () -> Void>()
    async let end = walk.send(.offer(offer), on: stream, from: Self.small.source, cancelling: cancels.record)
    await eventually { sent.all == [.offer(offer)] }
    let cancel = try #require(cancels.last)
    cancel()
    #expect(await end == .failed(.cancelled))
    #expect(sent.all == [.offer(offer), .failed(.cancelled)])
    // Finished once, after the failure.
    #expect(finishes.all == [2])
  }

  @Test("a fresh send cancelled before it opens sends nothing, not even its offer")
  func cancelBeforeOffer() async throws {
    let (walk, offer) = try Self.offer(Self.small)
    let sent = Recorder<FileMessage>()
    let (held, _) = AsyncStream<Void>.makeStream()
    let stream = Self.receiver([], leading: 1, held: held, sent: sent, bytes: Recorder(), finishes: Recorder())
    let end = await walk.send(.offer(offer), on: stream, from: Self.small.source, cancelling: { $0() })
    #expect(end == .failed(.cancelled))
    #expect(sent.all.isEmpty)
  }

  @Test("an offer the pace says was cancelled before it went sends nothing, though the cancel wasn't told yet")
  func paceCancelledBeforeOffer() async throws {
    let (walk, offer) = try Self.offer(Self.small)
    let sent = Recorder<FileMessage>()
    let (held, _) = AsyncStream<Void>.makeStream()
    let stream = Self.receiver([], leading: 1, held: held, sent: sent, bytes: Recorder(), finishes: Recorder())
    var pace = SideStream<FileMessage>.unpaced()
    pace.cancelled = { true }
    let end = await walk.send(.offer(offer), on: stream, from: Self.small.source, pace: pace)
    #expect(end == .failed(.cancelled))
    #expect(sent.all.isEmpty)
  }

  @Test("a resume opens with nothing of its own, and a cancel before the answer tells the receiver and ends it")
  func resumeOpening() async throws {
    let (walk, offer) = try Self.offer(Self.small)
    let sent = Recorder<FileMessage>()
    let finishes = Recorder<Int>()
    let (held, _) = AsyncStream<Void>.makeStream()
    let reading = Recorder<Int>()
    let stream = Self.receiver(
      [],
      leading: 1,
      held: held,
      sent: sent,
      bytes: Recorder(),
      reading: reading,
      finishes: finishes
    )
    let cancels = Recorder<@Sendable () -> Void>()
    let resume = try #require(FileResume(offer: offer))
    async let end = walk.send(
      .resume(resume),
      on: stream,
      from: Self.small.source,
      cancelling: cancels.record
    )
    await eventually { !reading.all.isEmpty }
    #expect(sent.all.isEmpty)
    let cancel = try #require(cancels.last)
    cancel()
    #expect(await end == .failed(.cancelled))
    #expect(sent.all == [.failed(.cancelled)])
    #expect(finishes.all == [1])
  }

  @Test("cancelled before its answer, a fresh or resumed send ends cancelled, and the answer after it sends nothing")
  func cancelThenAnswer() async throws {
    let (walk, offer) = try Self.offer(Self.small)
    for (resumed, answer) in [(false, FileMessage.accept), (true, .held(try Self.held()))] {
      let sent = Recorder<FileMessage>()
      let finishes = Recorder<Int>()
      let reading = Recorder<Int>()
      let (gate, open) = AsyncStream<Void>.makeStream()
      // The first read waits for the gate, so the answer comes only once the cancel was heard.
      let stream = Self.receiver(
        [.message(answer)],
        leading: 0,
        held: gate,
        sent: sent,
        bytes: Recorder(),
        reading: reading,
        finishes: finishes
      )
      let cancels = Recorder<@Sendable () -> Void>()
      async let end = Self.open(walk, offer, resumed: resumed, on: stream, cancelling: cancels.record)
      await eventually { !reading.all.isEmpty }
      let cancel = try #require(cancels.last)
      cancel()
      #expect(await end == .failed(.cancelled))
      open.yield()
      await settle()
      let told: [FileMessage] = (resumed ? [] : [.offer(offer)]) + [.failed(.cancelled)]
      #expect(sent.all == told)
      #expect(finishes.all == [told.count])
    }
  }

  @Test("answered, then cancelled while it waits for credit, a fresh or resumed send tells the receiver, then finishes")
  func answerThenCancel() async throws {
    let (walk, offer) = try Self.offer(Self.large)
    for (resumed, answer) in [(false, FileMessage.accept), (true, .held(try Self.held()))] {
      let sent = Recorder<FileMessage>()
      let finishes = Recorder<Int>()
      let bytes = Recorder<Int>()
      let (held, _) = AsyncStream<Void>.makeStream()
      let stream = Self.receiver(
        [.message(answer)],
        leading: 1,
        held: held,
        sent: sent,
        bytes: bytes,
        finishes: finishes
      )
      let cancels = Recorder<@Sendable () -> Void>()
      async let end = Self.open(
        walk,
        offer,
        resumed: resumed,
        on: stream,
        source: Self.large,
        cancelling: cancels.record
      )
      await eventually { bytes.all.reduce(0, +) > FileCredit.window - FileData.longest }
      let cancel = try #require(cancels.last)
      cancel()
      #expect(await end == .failed(.cancelled))
      let opened: FileMessage = resumed ? .from(FileFrom(offset: 0)) : .offer(offer)
      #expect(sent.all.first == opened)
      #expect(sent.last == .failed(.cancelled))
      #expect(!sent.all.contains(.done))
      #expect(finishes.all == [sent.all.count])
    }
  }

  @Test("once taken, fresh or resumed, a send reads its stream with one reader at a time and lands")
  func oneReader() async throws {
    let (walk, offer) = try Self.offer(Self.small)
    for (resumed, opening) in [(false, FileMessage.accept), (true, .held(try Self.held()))] {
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

  // Where the receiver stands when nothing of the first item was held.
  private static func held() throws -> FileHeld {
    let digest = try #require(FilePrefix.digest(of: .bytes(Data()), count: 0))
    return FileHeld(item: 0, offset: 0, digest: digest)
  }

  // Sends the walk on a stream that took it, fresh or taken up, with no wait for the receiver once it is over.
  private static func open(
    _ walk: FileWalk,
    _ offer: FileOffer,
    resumed: Bool,
    on stream: SideStream<FileMessage>,
    source: FileTree = small,
    cancelling: (@escaping @Sendable () -> Void) -> Void = { _ in }
  ) async -> FileEnd {
    let resume = resumed ? FileResume(offer: offer) : nil
    let opening = resume.map(FileSending.Opening.resume) ?? .offer(offer)
    return await walk.send(opening, on: stream, from: source.source, cancelling: cancelling, lingering: {})
  }
}
