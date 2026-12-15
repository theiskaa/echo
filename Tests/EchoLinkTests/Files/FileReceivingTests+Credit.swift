import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoLink

// The credit a receiver gives back: each message's cost counted once as it comes and once as it is written.
extension FileReceivingTests {
  // Receives these messages, then the end of the stream, for an offer of `items` items and `size` bytes, into a store
  // whose writes fail unless `writes`: how it ended, every credit it gave back, in bytes, and each message read and
  // credit given, in order.
  private static func credits(
    _ messages: [FileMessage],
    items: UInt32 = 1,
    size: Int,
    writes: Bool = true
  ) async throws -> (arrival: FileArrival, credits: [UInt32], steps: [String]) {
    let offer = try #require(FileOffer(purpose: .dropped, items: items, bytes: UInt64(size), name: "a"))
    let waiting = Mutex(messages.map { $0.encoded() })
    let credits = Recorder<UInt32>()
    let steps = Recorder<String>()
    let stream = SideStream<FileMessage>(
      send: { bytes in
        let kind = bytes[bytes.startIndex + Framing.headerSize - 1]
        if case .credit(let credit)? = try? FileMessage.decode(kind: kind, body: bytes.dropFirst(Framing.headerSize)) {
          credits.record(credit.bytes)
          steps.record("credit \(credit.bytes)")
        }
      },
      receive: { _ in
        guard let next = waiting.withLock({ $0.isEmpty ? nil : $0.removeFirst() }) else {
          return nil
        }
        let kind = next[next.startIndex + Framing.headerSize - 1]
        steps.record("read \(kind)")
        return (kind, next.dropFirst(Framing.headerSize))
      },
      finish: {},
      end: {}
    )
    let tree = FileTree()
    var store = tree.store(at: "/in")
    let file = store.file
    store.file = { path in
      file(path)
        .map { opened in FileWrite(write: { writes && opened.write($0) }, close: opened.close) }
    }
    let arrival = await FileReceiving.receive(offer, on: stream, into: store)
    return (arrival, credits.all, steps.all)
  }

  @Test("a plain file gives credit back each time 64 KiB more is written, of exactly what was, its entry first")
  func plainCredits() async throws {
    let messages = try Self.file() + [.done]
    let (arrival, credits, _) = try await Self.credits(messages, size: Self.bytes.count)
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
    let (arrival, credits, _) = try await Self.credits(messages, items: 2, size: Self.bytes.count)
    #expect(arrival == .arrived(["f"]))
    #expect(credits == [])
  }

  @Test("a receiver cut partway gives back what it wrote up to there, and nothing for the end of the stream")
  func cutCredits() async throws {
    let file = try Self.file()
    let messages = Array(file.prefix(3))
    let (arrival, credits, _) = try await Self.credits(messages, size: Self.bytes.count)
    guard case .cut(let partial) = arrival else {
      Issue.record("not cut: \(arrival)")
      return
    }
    #expect(partial.written == UInt64(2 * FileData.longest))
    #expect(credits == [65_567, 65_541])
  }

  @Test("a packed block crossing 64 KiB gives credit for its header and slices as they come, before it is whole")
  func packedTopUps() async throws {
    // Noise, then zeros, so the block packs smaller than it unpacks to and still takes three slices.
    let held = try Self.file(Data.noise(150_000) + Data(count: 200_000))
    let bytes = FileBlock.bytes(of: held)
    let packed = try #require(FilePacking.pack(bytes, with: .lzfse, room: bytes.count + 4_096))
    let header = try Self.header(.lzfse, unpacked: bytes.count, packed: packed.count)
    let slices = try Self.slices(packed)
    try #require(slices.count == 3)
    let (arrival, credits, steps) = try await Self.credits([header] + slices + [.done], size: 350_000)
    let first = header.encoded().count + Framing.headerSize + FileData.longest
    let second = Framing.headerSize + FileData.longest
    #expect(arrival == .arrived(["a"]))
    #expect(credits == [UInt32(first), UInt32(second)])
    let kind = { (message: FileMessage) in message.encoded()[Framing.headerSize - 1] }
    let (block, slice, done) = (kind(header), kind(slices[0]), kind(.done))
    let expected = [
      "read \(block)", "read \(slice)", "credit \(first)", "read \(slice)", "credit \(second)", "read \(slice)",
      "read \(done)",
    ]
    #expect(steps == expected)
  }

  @Test("messages that cost nothing give no credit, and a top-up comes only once a whole one is written")
  func topUpBoundary() async throws {
    let path = try Self.path("a")
    let probe = try Self.entry(1, at: path)
    let short = SideCredit.topUp - SideCredit.cost(of: probe) - Framing.headerSize - 1
    let entry = try Self.entry(short + 1, at: path)
    let below = [entry, .data(try #require(FileData(Data.noise(short))))]
    let (_, none, _) = try await Self.credits(below, size: short + 1)
    let after = below + [.data(try #require(FileData(Data([1])))), .done]
    let (arrival, some, _) = try await Self.credits(after, size: short + 1)
    #expect(none == [])
    #expect(arrival == .arrived(["a"]))
    #expect(some == [UInt32(SideCredit.topUp + Framing.headerSize)])
  }

  @Test("written to exactly 64 KiB, a receiver gives back exactly 64 KiB, and a byte short of it nothing")
  func exactTopUp() async throws {
    let path = try Self.path("a")
    let probe = try Self.entry(1, at: path)
    let last = FileMessage.data(try #require(FileData(Data([1]))))
    let short = SideCredit.topUp - SideCredit.cost(of: probe) - Framing.headerSize - SideCredit.cost(of: last)
    let entry = try Self.entry(short + 1, at: path)
    let below = [entry, .data(try #require(FileData(Data.noise(short))))]
    let (_, none, _) = try await Self.credits(below, size: short + 1)
    let (arrival, exact, _) = try await Self.credits(below + [last, .done], size: short + 1)
    #expect(SideCredit.cost(of: entry) + Framing.headerSize + short == SideCredit.topUp - SideCredit.cost(of: last))
    #expect(none == [])
    #expect(arrival == .arrived(["a"]))
    #expect(exact == [UInt32(SideCredit.topUp)])
  }

  @Test("a message whose write failed gives no credit, though its cost alone crosses 64 KiB")
  func failedWrite() async throws {
    let file = try Self.file()
    let messages = [file[0], file[1]]
    try #require(SideCredit.cost(of: file[0]) + SideCredit.cost(of: file[1]) >= SideCredit.topUp)
    let (arrival, credits, _) = try await Self.credits(messages, size: Self.bytes.count, writes: false)
    #expect(arrival == .failed(.couldntWrite))
    #expect(credits == [])
  }
}
