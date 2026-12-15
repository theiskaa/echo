import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoLink

// The credit a receiver gives back: each message's cost counted once as it comes and once as it is written.
extension FileReceivingTests {
  // Receives these messages, then the end of the stream, for an offer of `items` items and `size` bytes: how it ended
  // and every credit it gave back, in bytes.
  private static func credits(
    _ messages: [FileMessage],
    items: UInt32 = 1,
    size: Int
  ) async throws -> (arrival: FileArrival, credits: [UInt32]) {
    let offer = try #require(FileOffer(purpose: .dropped, items: items, bytes: UInt64(size), name: "a"))
    let waiting = Mutex(messages.map { $0.encoded() })
    let credits = Recorder<UInt32>()
    let stream = SideStream<FileMessage>(
      send: { bytes in
        let kind = bytes[bytes.startIndex + Framing.headerSize - 1]
        if case .credit(let credit)? = try? FileMessage.decode(kind: kind, body: bytes.dropFirst(Framing.headerSize)) {
          credits.record(credit.bytes)
        }
      },
      receive: { _ in
        guard let next = waiting.withLock({ $0.isEmpty ? nil : $0.removeFirst() }) else {
          return nil
        }
        return (next[next.startIndex + Framing.headerSize - 1], next.dropFirst(Framing.headerSize))
      },
      finish: {},
      end: {}
    )
    let tree = FileTree()
    let arrival = await FileReceiving.receive(offer, on: stream, into: tree.store(at: "/in"))
    return (arrival, credits.all)
  }

  @Test("a plain file gives credit back each time 64 KiB more is written, of exactly what was, its entry first")
  func plainCredits() async throws {
    let messages = try Self.file() + [.done]
    let (arrival, credits) = try await Self.credits(messages, size: Self.bytes.count)
    #expect(arrival == .arrived(["a"]))
    // The entry's 26 bytes and three whole pieces of 64 KiB with their headers; the last short piece is held back.
    #expect(credits == [65_567, 65_541, 65_541])
  }

  @Test("a packed block of entries and data costs its header and slices, what it holds nothing")
  func packedCredits() async throws {
    let folder = FileMessage.entry(try #require(FileEntry(path: try Self.path("f"), changed: 0, item: .folder)))
    let inner = try Self.entry(Self.bytes.count, at: try Self.path("f", "a"))
    let held = try Self.file()
      .dropFirst()
    let messages = try Self.packed([folder, inner] + held) + [.done]
    let (arrival, credits) = try await Self.credits(messages, items: 2, size: Self.bytes.count)
    #expect(arrival == .arrived(["f"]))
    #expect(credits == [])
  }

  @Test("a receiver cut partway gives back what it wrote up to there, and nothing for the end of the stream")
  func cutCredits() async throws {
    let file = try Self.file()
    let messages = Array(file.prefix(3))
    let (arrival, credits) = try await Self.credits(messages, size: Self.bytes.count)
    guard case .cut(let partial) = arrival else {
      Issue.record("not cut: \(arrival)")
      return
    }
    #expect(partial.written == UInt64(2 * FileData.longest))
    #expect(credits == [65_567, 65_541])
  }

  @Test("messages that cost nothing give no credit, and a top-up comes only once a whole one is written")
  func topUpBoundary() async throws {
    let path = try Self.path("a")
    let probe = try Self.entry(1, at: path)
    let short = SideCredit.topUp - SideCredit.cost(of: probe) - Framing.headerSize - 1
    let entry = try Self.entry(short + 1, at: path)
    let below = [entry, .data(try #require(FileData(Data.noise(short))))]
    let (_, none) = try await Self.credits(below, size: short + 1)
    let after = below + [.data(try #require(FileData(Data([1])))), .done]
    let (arrival, some) = try await Self.credits(after, size: short + 1)
    #expect(none == [])
    #expect(arrival == .arrived(["a"]))
    #expect(some == [UInt32(SideCredit.topUp + Framing.headerSize)])
  }
}
