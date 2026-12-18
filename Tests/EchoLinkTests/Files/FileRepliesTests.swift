import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoLink

// What a sender makes of each kind of reply, before the receiver took the transfer and after: its direction ending,
// a read that fails, a reply that isn't a message of the lane, and a message that doesn't belong there.
@Suite(.timeLimit(.minutes(1)))
struct FileRepliesTests {
  // One read of the receiver's direction, as the stream gives it.
  enum Reply: Sendable, CustomTestStringConvertible {
    case message(FileMessage)
    case ended
    case failed
    case malformed

    var testDescription: String {
      switch self {
      case .message(let message): "\(message)"
      case .ended: "ended"
      case .failed: "failed"
      case .malformed: "malformed"
      }
    }
  }

  // No quiet limit passes and no time goes by: no test here is about either.
  static let pace = FileSending.Pace(
    piece: { FileData.longest },
    sent: { _ in 0 },
    wait: { _ in },
    now: { .zero },
    quiet: ManualClock.never
  )
  static let never: @Sendable () async -> Void = { try? await ManualClock.never(.seconds(1)) }
  static let small = FileTree(["/d": .folder, "/d/a": .file(Data("abc".utf8), runs: false)])
  static let large = FileTree(["/d": .folder, "/d/a": .file(.noise(4 * FileCredit.window), runs: false)])
  static let landed = FileMessage.landed(FileLanding(outcome: .saved, name: "a"))

  // The receiver's end, played from `replies`, each read taking the next; the reads after the first `leading` wait
  // until `held` lets them, and every read past the last waits for good. What the sender sent is kept, so are the
  // bytes on the lane it came to, how many reads were under way as each began, and, each time the sender finished its
  // direction, how many messages it had sent by then. A send of `failing` goes, though the sender is told it failed.
  static func receiver(
    _ replies: [Reply],
    leading: Int,
    held: AsyncStream<Void>,
    sent: Recorder<FileMessage>,
    bytes: Recorder<Int>,
    reading: Recorder<Int> = Recorder(),
    finishes: Recorder<Int> = Recorder(),
    failing: FileMessage? = nil
  ) -> SideStream<FileMessage> {
    let waiting = Mutex(replies)
    let read = Mutex(0)
    let inFlight = Mutex(0)
    return SideStream<FileMessage>(
      send: { (framed: Data) async throws(LinkError) in
        let kind = framed[framed.startIndex + Framing.headerSize - 1]
        guard let message = try? FileMessage.decode(kind: kind, body: framed.dropFirst(Framing.headerSize)) else {
          return
        }
        sent.record(message)
        bytes.record(SideCredit.cost(of: message))
        if message == failing {
          throw .closed
        }
      },
      receive: { (_: Int) async throws(LinkError) -> (kind: UInt8, body: Data)? in
        reading.record(
          inFlight.withLock { count in
            count += 1
            return count
          }
        )
        defer { inFlight.withLock { $0 -= 1 } }
        if read.withLock({ count in
          count += 1
          return count
        }) > leading {
          for await _ in held {
            break
          }
        }
        guard let reply = waiting.withLock({ $0.isEmpty ? nil : $0.removeFirst() }) else {
          try? await ManualClock.never(.seconds(1))
          throw .closed
        }
        switch reply {
        case .message(let message):
          let framed = message.encoded()
          return (framed[framed.startIndex + Framing.headerSize - 1], framed.dropFirst(Framing.headerSize))
        case .ended:
          return nil
        case .failed:
          throw .closed
        case .malformed:
          return (0xEE, Data([1, 2, 3]))
        }
      },
      finish: { finishes.record(sent.all.count) },
      end: {}
    )
  }

  static func offer(_ tree: FileTree) throws -> (FileWalk, FileOffer) {
    let walk = FileWalk([URL(filePath: "/d/a")], source: tree.source)
    let offer = try #require(
      FileOffer(purpose: .dropped, items: UInt32(walk.items.count), bytes: walk.bytes, name: "a")
    )
    return (walk, offer)
  }

  @Test(
    "an offer answered by the end, a failed read or a malformed reply is dropped, and by an odd message fails",
    arguments: [
      (Reply.ended, FileEnd.dropped), (.failed, .dropped), (.malformed, .dropped),
      (.message(.done), .failed(.badEntry)), (.message(landed), .failed(.badEntry)),
    ]
  )
  func beforeAcceptance(_ reply: Reply, _ expected: FileEnd) async throws {
    let (walk, offer) = try Self.offer(Self.small)
    let sent = Recorder<FileMessage>()
    let (held, _) = AsyncStream<Void>.makeStream()
    let stream = Self.receiver([reply], leading: 1, held: held, sent: sent, bytes: Recorder())
    let end = await FileSending.send(
      walk,
      as: offer,
      on: stream,
      source: Self.small.source,
      pace: Self.pace,
      cancelling: { _ in },
      lingering: Self.never,
      progress: { _ in }
    )
    #expect(end == expected)
    let failed = expected == .failed(.badEntry)
    #expect(sent.all == [.offer(offer)] + (failed ? [.failed(.badEntry)] : []))
  }

  @Test(
    "a resume answered by the end, a failed read or a malformed reply is dropped, and by an odd message fails",
    arguments: [
      (Reply.ended, FileEnd.dropped), (.failed, .dropped), (.malformed, .dropped),
      (.message(.done), .failed(.badEntry)), (.message(.accept), .failed(.badEntry)),
    ]
  )
  func resumeAnswer(_ reply: Reply, _ expected: FileEnd) async throws {
    let (walk, offer) = try Self.offer(Self.small)
    let sent = Recorder<FileMessage>()
    let (held, _) = AsyncStream<Void>.makeStream()
    let stream = Self.receiver([reply], leading: 1, held: held, sent: sent, bytes: Recorder())
    let end = await FileSending.resume(
      walk,
      as: FileResume(offer: offer),
      on: stream,
      source: Self.small.source,
      pace: Self.pace,
      cancelling: { _ in },
      lingering: Self.never,
      progress: { _ in }
    )
    #expect(end == expected)
    #expect(sent.all == (expected == .failed(.badEntry) ? [.failed(.badEntry)] : []))
  }

  @Test(
    "after done, the end, a failed read or a malformed reply leave it unanswered, and an odd message fails it unsaid",
    arguments: [
      (Reply.ended, FileEnd.unanswered), (.failed, .unanswered), (.malformed, .unanswered),
      (.message(.accept), .failed(.badEntry)), (.message(.done), .failed(.badEntry)),
    ]
  )
  func afterDone(_ reply: Reply, _ expected: FileEnd) async throws {
    let (walk, offer) = try Self.offer(Self.small)
    let sent = Recorder<FileMessage>()
    let (held, hold) = AsyncStream<Void>.makeStream()
    let stream = Self.receiver([.message(.accept), reply], leading: 1, held: held, sent: sent, bytes: Recorder())
    async let end = FileSending.send(
      walk,
      as: offer,
      on: stream,
      source: Self.small.source,
      pace: Self.pace,
      cancelling: { _ in },
      lingering: {},
      progress: { _ in }
    )
    await eventually { sent.last == .done }
    hold.yield()
    #expect(await end == expected)
    #expect(sent.last == .done)
  }

  @Test("done the sender is told failed, though it may have gone, leaves the transfer unanswered, not cut")
  func doneMayHaveGone() async throws {
    let (walk, offer) = try Self.offer(Self.small)
    let sent = Recorder<FileMessage>()
    let (held, _) = AsyncStream<Void>.makeStream()
    let stream = Self.receiver(
      [.message(.accept)],
      leading: 1,
      held: held,
      sent: sent,
      bytes: Recorder(),
      failing: .done
    )
    let end = await FileSending.send(
      walk,
      as: offer,
      on: stream,
      source: Self.small.source,
      pace: Self.pace,
      cancelling: { _ in },
      lingering: {},
      progress: { _ in }
    )
    #expect(end == .unanswered)
    #expect(sent.last == .done)
  }

  @Test(
    "waiting for credit, the end, a failed read or a malformed reply cuts the transfer, and an odd message fails it",
    arguments: [
      (Reply.ended, FileEnd.cut), (.failed, .cut), (.malformed, .cut),
      (.message(.accept), .failed(.badEntry)), (.message(.done), .failed(.badEntry)),
    ]
  )
  func waitingForCredit(_ reply: Reply, _ expected: FileEnd) async throws {
    let (walk, offer) = try Self.offer(Self.large)
    let sent = Recorder<FileMessage>()
    let bytes = Recorder<Int>()
    let (held, hold) = AsyncStream<Void>.makeStream()
    let stream = Self.receiver([.message(.accept), reply], leading: 1, held: held, sent: sent, bytes: bytes)
    async let end = FileSending.send(
      walk,
      as: offer,
      on: stream,
      source: Self.large.source,
      pace: Self.pace,
      cancelling: { _ in },
      lingering: {},
      progress: { _ in }
    )
    await eventually { bytes.all.reduce(0, +) > FileCredit.window - FileData.longest }
    hold.yield()
    #expect(await end == expected)
    let failed = expected == .failed(.badEntry)
    #expect((sent.last == .failed(.badEntry)) == failed)
    #expect(!sent.all.contains(.done))
  }

  @Test("a failure the receiver said before a send that the link cut ends the transfer failed, not cut")
  func failedBeforeCut() async throws {
    let (walk, offer) = try Self.offer(Self.small)
    let replies = Mutex<[FileMessage]>([.accept, .failed(.couldntWrite)])
    let stream = SideStream<FileMessage>(
      send: { (framed: Data) async throws(LinkError) in
        let kind = framed[framed.startIndex + Framing.headerSize - 1]
        let message = try? FileMessage.decode(kind: kind, body: framed.dropFirst(Framing.headerSize))
        guard case .offer = message else {
          throw .closed
        }
      },
      receive: { (_: Int) async throws(LinkError) -> (kind: UInt8, body: Data)? in
        guard let reply = replies.withLock({ $0.isEmpty ? nil : $0.removeFirst() }) else {
          return nil
        }
        let framed = reply.encoded()
        return (framed[framed.startIndex + Framing.headerSize - 1], framed.dropFirst(Framing.headerSize))
      },
      finish: {},
      end: {}
    )
    let end = await FileSending.send(
      walk,
      as: offer,
      on: stream,
      source: Self.small.source,
      pace: Self.pace,
      cancelling: { _ in },
      lingering: Self.never,
      progress: { _ in }
    )
    #expect(end == .failed(.couldntWrite))
  }
}
